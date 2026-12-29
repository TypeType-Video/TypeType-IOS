import Combine
import Foundation

// A video sent from the player to a TV. The phone waits with its picture frozen until the TV leaves the video, goes
// away, or the person takes it back.
@MainActor
final class LiveTVHandoff: ObservableObject {
  enum Phase: Equatable {
    case opening
    case playing
  }

  nonisolated static let patience = 20
  nonisolated static let longestAbsence = 10

  @Published private(set) var phase = Phase.opening
  let remote: LiveRemoteControlModel
  let service: LiveRemoteServiceProtocol
  let streams: LiveRemoteStreams
  var onEnd: ((Ending, TimeInterval?) -> Void)?
  private let url: String
  private let start: TimeInterval?
  private let shownBefore: String?
  private let wasClosed: Bool
  private let tick: @Sendable () async throws -> Void
  private var lastPosition: TimeInterval?
  private var arrivedAs: String?
  // Until then the video shown may be the last one of the TV, on which it opens before it takes the one sent.
  private var isSettled = false
  private var hasEnded = false
  private var tasks: [Task<Void, Never>] = []
  private var absence: Task<Void, Never>?
  private var observations = Set<AnyCancellable>()

  init(
    url: String, start: TimeInterval?, device: LiveRemoteState, service: LiveRemoteServiceProtocol, streams: LiveRemoteStreams,
    tick: @escaping @Sendable () async throws -> Void = { try await Task.sleep(for: .seconds(1)) }
  ) {
    self.url = url
    self.start = start
    shownBefore = device.video?.url
    wasClosed = device.screen == .standby
    self.service = service
    self.streams = streams
    self.tick = tick
    remote = LiveRemoteControlModel(device: device, service: service, streams: streams)
    remote.$problem.sink { [weak self] problem in if problem == .offline { self?.miss() } }.store(in: &observations)
    remote.objectWillChange.sink { [weak self] in self?.objectWillChange.send() }.store(in: &observations)
  }

  var deviceName: String { remote.state.name.isEmpty ? String(localized: "TV") : remote.state.name }

  var isPlaying: Bool { phase == .playing && remote.state.playing }

  var duration: TimeInterval { phase == .playing && isSettled ? TimeInterval(remote.state.durationMs) / 1_000 : 0 }

  func position(at date: Date) -> TimeInterval {
    guard phase == .playing, isSettled, remote.state.positionMs > 0 || remote.state.playing else { return start ?? 0 }
    return remote.position(at: date)
  }

  func begin() {
    tasks = [
      Task { [weak self] in await self?.follow() },
      Task { [weak self] in await self?.open() },
      Task { [weak self] in await self?.waitForTheTV() },
    ]
  }

  func toggle() {
    guard phase == .playing else { return }
    remote.send(remote.state.playing ? .pause : .play)
  }

  func seek(to seconds: TimeInterval) {
    guard phase == .playing, duration > 0 else { return }
    remote.send(.seek(positionMs: Int64(min(max(seconds, 0), duration) * 1_000)))
  }

  func skip(_ seconds: Int) {
    guard phase == .playing, duration > 0 else { return }
    remote.send(.skip(milliseconds: Int64(seconds) * 1_000))
  }

  func takeBack() {
    if phase == .playing {
      noteState()
      remote.send(.pause)
    }
    end(.takenBack)
  }

  func cancel() {
    end(.cancelled)
  }

  private func open() async {
    do {
      let position = start.map { Int64($0 * 1_000) }
      try await service.send(.open(url: url, positionMs: position), to: remote.state.deviceID)
    } catch is CancellationError {
      return
    } catch {
      AppLogger.network.failure("Sending a video to the TV", error)
      end(error as? LiveRemoteFailure == .offline ? .offline : .refused)
    }
  }

  private func follow() async {
    while !hasEnded {
      for await state in streams.states(deviceID: remote.state.deviceID) {
        guard !hasEnded else { return }
        absence?.cancel()
        absence = nil
        // Read before the new state: a TV that moved on no longer says where the video was.
        noteState()
        remote.receive(.state(state))
        judge(state)
      }
      guard !hasEnded, !Task.isCancelled else { return }
      miss()
      guard (try? await streams.pause(.seconds(1))) != nil else { return }
    }
  }

  // A TV leaves for a few seconds when it changes network; a closed one also does while the app starts there.
  private func miss() {
    guard absence == nil, !hasEnded, phase == .playing || !wasClosed else { return }
    noteState()
    absence = Task { [weak self, tick] in
      for _ in 0..<Self.longestAbsence {
        guard (try? await tick()) != nil, !Task.isCancelled else { return }
      }
      self?.end(.left)
    }
  }

  private func judge(_ state: LiveRemoteState) {
    // A paused TV keeps its video behind its screen saver.
    let shown = state.screen == .standby ? nil : state.video?.url
    if phase == .playing {
      // Between two videos a TV shows its player before it names the next one.
      if shown == nil, state.screen == .player { return }
      if let shown, isSent(shown) { return settle(on: shown) }
      if isSettled { return end(shown == nil ? .stopped : .moved) }
      phase = .opening
      arrivedAs = nil
    }
    guard let shown, isArrival(shown) else { return }
    phase = .playing
    settle(on: shown)
  }

  private func settle(on shown: String) {
    if arrivedAs != shown { lastPosition = nil }
    arrivedAs = shown
    if LiveRemoteVideoIdentity.matches(shown, url) { isSettled = true }
  }

  private func isArrival(_ shown: String) -> Bool {
    if isSent(shown) { return true }
    guard let shownBefore else { return true }
    return !LiveRemoteVideoIdentity.matches(shown, shownBefore)
  }

  private func isSent(_ shown: String) -> Bool {
    LiveRemoteVideoIdentity.matches(shown, url) || arrivedAs.map { LiveRemoteVideoIdentity.matches(shown, $0) } == true
  }

  private func noteState() {
    guard phase == .playing, isSettled, remote.state.positionMs > 0 else { return }
    lastPosition = remote.position(at: Date())
  }

  // Counted in ticks, not by the clock: a phone asleep in between has not listened to the TV.
  private func waitForTheTV() async {
    for _ in 0..<Self.patience {
      guard (try? await tick()) != nil, !Task.isCancelled, !isSettled else { return }
    }
    if phase == .opening { return end(.silent) }
    isSettled = true
  }

  private func end(_ ending: Ending) {
    guard !hasEnded else { return }
    hasEnded = true
    tasks.forEach { $0.cancel() }
    tasks = []
    absence?.cancel()
    onEnd?(ending, lastPosition)
  }
}
