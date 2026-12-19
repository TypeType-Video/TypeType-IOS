import Foundation

// One player at a time. The next Short only gets its session prepared, once the current one shows its picture.
@MainActor
final class LiveShortsPlayback: ObservableObject {
  @Published private(set) var controller: LivePlayerController?
  private let makePlayer: LivePlaybackCoordinator.PlayerFactory
  private let prepare: (LiveVideoItem) -> Void
  private let savesData: () -> Bool
  private var startTask: Task<Void, Never>?
  private var shownID: String?

  init(
    makePlayer: @escaping LivePlaybackCoordinator.PlayerFactory,
    prepare: @escaping (LiveVideoItem) -> Void,
    savesData: @escaping () -> Bool
  ) {
    self.makePlayer = makePlayer
    self.prepare = prepare
    self.savesData = savesData
  }

  convenience init(dependencies: AppDependencies) {
    self.init(
      makePlayer: { LivePlayerController(video: $0, dependencies: dependencies, autoplay: $1) },
      prepare: { dependencies.playbackPrewarmer?.prewarm($0, startsAtZero: true) },
      savesData: { dependencies.connectivityMonitor.isDataSaving }
    )
  }

  func show(_ short: LiveVideoItem, next: LiveVideoItem?) {
    guard shownID != short.id else { return }
    let isFirst = shownID == nil
    stop()
    shownID = short.id
    startTask = Task { [weak self] in
      // A quick flick through several Shorts must not open a session for each one it passes.
      if !isFirst { try? await Task.sleep(for: Self.settling) }
      guard let self, !Task.isCancelled else { return }
      let player = makePlayer(short, true)
      player.requestedStart = 0
      player.onPlaybackEnded = { [weak player] in player?.replay() }
      controller = player
      if let next, !savesData() { player.afterFirstFrame { [prepare] in prepare(next) } }
      await player.loadIfNeeded()
    }
  }

  func toggle() {
    controller?.togglePlayback()
  }

  func pause() {
    guard controller?.state == .playing else { return }
    controller?.togglePlayback()
  }

  func stop() {
    startTask?.cancel()
    startTask = nil
    controller?.stop()
    controller = nil
    shownID = nil
  }

  private static let settling: Duration = .milliseconds(140)
}
