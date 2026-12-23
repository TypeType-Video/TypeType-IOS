import SwiftUI

// Quality, audio only and the stream details stay in the player's options button.
struct LiveTwitchWatchMoreMenu: View {
  let video: LiveVideoItem
  let dependencies: AppDependencies
  var offersQueue = true
  let onStartOver: (() -> Void)?
  @ObservedObject private var coordinator: LivePlaybackCoordinator
  @State private var presentsQueue = false
  @State private var sharedURL: URL?

  init(video: LiveVideoItem, dependencies: AppDependencies, offersQueue: Bool = true, onStartOver: (() -> Void)?) {
    self.video = video
    self.dependencies = dependencies
    self.offersQueue = offersQueue
    self.onStartOver = onStartOver
    coordinator = dependencies.playbackCoordinator
  }

  var body: some View {
    Menu {
      if let onStartOver {
        Button("Start over", systemImage: "arrow.counterclockwise", action: onStartOver)
      }
      Menu {
        LiveShareLinks(typeTypeURL: shareURL, originalURL: LiveShareURLBuilder.original(sourceURL: video.url)) { sharedURL = $0 }
      } label: {
        Label("Share", systemImage: "square.and.arrow.up")
      }
      LivePlayOnTVMenu(video: video, toasts: dependencies.toasts) { coordinator.controller?.pause() }
      LivePlaybackSleepTimerMenu(coordinator: coordinator) { Label("Sleep timer", systemImage: "timer") }
      if offersQueue, !coordinator.queue.videos.isEmpty {
        Button("Up next", systemImage: "list.and.film") { presentsQueue = true }
      }
    } label: {
      LiveBareActionLabel(icon: coordinator.sleepTimer.isActive ? "timer" : "ellipsis", isActive: coordinator.sleepTimer.isActive)
    }
    .tint(.primary)
    .accessibilityLabel(Text("More actions"))
    .accessibilityIdentifier("live.twitch.more")
    .liveShareSheet(url: $sharedURL)
    .sheet(isPresented: $presentsQueue) { LivePlaybackQueueSheet(coordinator: coordinator, deArrowStore: dependencies.deArrowStore) }
  }

  private var shareURL: URL? {
    LiveShareURLBuilder.video(serverURL: dependencies.serverStore.selectedServer()?.baseURL, sourceURL: video.url)
  }
}
