import SwiftUI

// Quality, audio only and the stream details stay in the player's options button.
struct LiveTwitchWatchMoreMenu: View {
  let video: LiveVideoItem
  let dependencies: AppDependencies
  let title: String?
  let offersQueue: Bool
  let onStartOver: (() -> Void)?
  @ObservedObject private var coordinator: LivePlaybackCoordinator
  @State private var presentsQueue = false
  @State private var presentsTVs = false
  @State private var sharedURL: URL?

  init(video: LiveVideoItem, dependencies: AppDependencies, title: String?, offersQueue: Bool, onStartOver: (() -> Void)?) {
    self.video = video
    self.dependencies = dependencies
    self.title = title
    self.offersQueue = offersQueue
    self.onStartOver = onStartOver
    coordinator = dependencies.playbackCoordinator
  }

  var body: some View {
    Menu {
      if let title {
        Section { entries } header: { Text(verbatim: title) }
      } else {
        entries
      }
    } label: {
      LiveBareActionLabel(icon: coordinator.sleepTimer.isActive ? "timer" : "ellipsis", isActive: coordinator.sleepTimer.isActive)
    }
    .tint(.primary)
    .accessibilityLabel(Text("More actions"))
    .accessibilityIdentifier("live.twitch.more")
    .liveShareSheet(url: $sharedURL)
    .sheet(isPresented: $presentsTVs) { LivePlayOnTVSheet(video: video, toasts: dependencies.toasts, player: coordinator.controller) }
    .sheet(isPresented: $presentsQueue) { LivePlaybackQueueSheet(coordinator: coordinator, deArrowStore: dependencies.deArrowStore) }
  }

  @ViewBuilder private var entries: some View {
    if let onStartOver {
      Button("Start over", systemImage: "arrow.counterclockwise", action: onStartOver)
    }
    Menu {
      LiveShareLinks(typeTypeURL: shareURL, originalURL: LiveShareURLBuilder.original(sourceURL: video.url)) { sharedURL = $0 }
    } label: {
      Label("Share", systemImage: "square.and.arrow.up")
    }
    LivePlayOnTVButton(video: video) { presentsTVs = true }
    LivePlaybackSleepTimerMenu(coordinator: coordinator) { Label("Sleep timer", systemImage: "timer") }
    if offersQueue, !coordinator.queue.videos.isEmpty {
      Button("Up next", systemImage: "list.and.film") { presentsQueue = true }
    }
  }

  private var shareURL: URL? {
    LiveShareURLBuilder.video(serverURL: dependencies.serverStore.selectedServer()?.baseURL, sourceURL: video.url)
  }
}
