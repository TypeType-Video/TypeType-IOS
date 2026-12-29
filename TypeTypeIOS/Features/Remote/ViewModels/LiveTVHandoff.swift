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

  enum Ending: Equatable {
    case takenBack
    case cancelled
    case offline
    case refused
    case silent
    case left
    case stopped
    case moved
  }

  nonisolated static let patience = 20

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
  private var hasEnded = false
  private var tasks: [Task<Void, Never>] = []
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
    remote.$problem.sink { [weak self] problem in if problem == .offline { self?.leave() } }.store(in: &observations)
    remote.objectWillChange.sink { [weak self] in self?.objectWillChange.send() }.store(in: &observations)
  }

  var deviceName: String { remote.state.name.isEmpty ? String(localized: "TV") : remote.state.name }

  var isPlaying: Bool { phase == .playing && remote.state.playing }

  var duration: TimeInterval { phase == .playing ? TimeInterval(remote.state.durationMs) / 1_000 : 0 }

  func position(at date: Date) -> TimeInterval {
    guard phase == .playing, remote.state.positionMs > 0 || remote.state.playing else { return start ?? 0 }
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
      for await event in streams.watch(deviceID: remote.state.deviceID, retry: { Self.retry($0) }) {
        guard !hasEnded else { return }
        if event == .gone { break }
        // Read before the new state: a TV that moved on no longer says where the video was.
        noteState()
        remote.receive(event)
        if case let .state(state) = event { judge(state) }
      }
      guard !hasEnded, !Task.isCancelled else { return }
      // A closed TV drops its line while the app starts there, then comes back.
      guard wasClosed, phase == .opening else { return leave() }
      guard (try? await streams.pause(.seconds(1))) != nil else { return }
    }
  }

  nonisolated private static func retry(_ attempt: Int) -> Duration {
    attempt < patience ? .seconds(1) : LiveRemoteStreams.backoff(attempt - patience)
  }

  private func judge(_ state: LiveRemoteState) {
    let shown = state.screen == .player ? state.video?.url : nil
    switch phase {
    case .opening:
      guard let shown, isArrival(shown) else { return }
      arrivedAs = shown
      phase = .playing
    case .playing:
      // Between two videos a TV shows its player before it names the next one.
      if state.screen != .player { return end(.stopped) }
      if let shown, !isSent(shown) { end(.moved) }
    }
  }

  private func isArrival(_ shown: String) -> Bool {
    if isSent(shown) { return true }
    guard let shownBefore else { return true }
    return !LiveRemoteVideoIdentity.matches(shown, shownBefore)
  }

  private func isSent(_ shown: String) -> Bool {
    LiveRemoteVideoIdentity.matches(shown, url) || arrivedAs.map { LiveRemoteVideoIdentity.matches(shown, $0) } == true
  }

  private func leave() {
    noteState()
    end(.left)
  }

  private func noteState() {
    guard phase == .playing, remote.state.positionMs > 0 else { return }
    lastPosition = remote.position(at: Date())
  }

  // Counted in ticks, not by the clock: a phone asleep in between has not listened to the TV.
  private func waitForTheTV() async {
    for _ in 0..<Self.patience {
      guard (try? await tick()) != nil, !Task.isCancelled, phase == .opening else { return }
    }
    if phase == .opening { end(.silent) }
  }

  private func end(_ ending: Ending) {
    guard !hasEnded else { return }
    hasEnded = true
    tasks.forEach { $0.cancel() }
    tasks = []
    onEnd?(ending, lastPosition)
  }
}

extension LiveTVHandoff.Ending {
  var message: String? {
    switch self {
    case .takenBack, .cancelled: nil
    case .offline: String(localized: "This TV is no longer online.")
    case .refused: String(localized: "The TV did not take the video.")
    case .silent: String(localized: "The TV did not answer.")
    case .left: String(localized: "The TV disconnected.")
    case .stopped: String(localized: "The TV stopped the video.")
    case .moved: String(localized: "The TV moved to another video.")
    }
  }
}
