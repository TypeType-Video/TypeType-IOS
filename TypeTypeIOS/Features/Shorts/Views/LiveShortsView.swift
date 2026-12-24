import SwiftUI

struct LiveShortsView: View {
  @ObservedObject var feed: LiveShortsFeed
  let dependencies: AppDependencies
  @StateObject private var playback: LiveShortsPlayback
  @ObservedObject private var coordinator: LivePlaybackCoordinator
  @State private var currentID: String?
  @State private var channelURL: String?
  @State private var commented: LiveVideoItem?
  @State private var isShown = false
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.dismiss) private var dismiss
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  init(feed: LiveShortsFeed, start: LiveVideoItem, dependencies: AppDependencies) {
    self.feed = feed
    self.dependencies = dependencies
    coordinator = dependencies.playbackCoordinator
    _playback = StateObject(wrappedValue: LiveShortsPlayback(dependencies: dependencies))
    _currentID = State(initialValue: start.id)
  }

  var body: some View {
    GeometryReader { proxy in
      LiveHiddenVideosReader(dependencies.hiddenVideos) { hidden in
        pages(hidden.visible(feed.shorts), insets: proxy.safeAreaInsets)
      }
    }
    .liveTouchCloses(commented != nil) { commented = nil }
    .background(Color.black.ignoresSafeArea())
    .environment(\.colorScheme, .dark)
    .liveRoutes()
    .navigationTitle("Shorts")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar { ToolbarItem(placement: .principal) { Color.clear.frame(width: 1, height: 1).accessibilityHidden(true) } }
    .toolbarBackground(.hidden, for: .navigationBar)
    .toolbarColorScheme(.dark, for: .navigationBar)
    .toolbar(.hidden, for: .tabBar)
    .onAppear {
      isShown = true
      coordinator.setAside(true)
      showCurrent()
    }
    .onDisappear {
      isShown = false
      playback.stop()
      coordinator.setAside(false)
    }
    .onChange(of: scenePhase) { _, phase in
      if phase == .background { playback.pause() }
    }
    .onChange(of: coordinator.presentation) { _, presentation in
      if presentation == .expanded { playback.pause() }
      // A video opened from a comment or another app comes over the Shorts, then waits aside again.
      if isShown { coordinator.setAside(presentation != .expanded) }
    }
    .navigationDestination(item: $channelURL) { url in
      LiveChannelView(channelURL: url, dependencies: dependencies)
    }
    .sheet(item: $commented) { short in
      LiveShortCommentsSheet(
        short: short,
        dependencies: dependencies,
        onSeek: { playback.controller?.seek(to: $0) },
        onChannel: openChannel
      )
    }
  }

  private func pages(_ shorts: [LiveVideoItem], insets: EdgeInsets) -> some View {
    ScrollView(.vertical) {
      LazyVStack(spacing: 0) {
        ForEach(shorts) { short in
          LiveShortPage(
            short: short,
            controller: short.id == currentID ? playback.controller : nil,
            isCurrent: short.id == currentID,
            insets: insets,
            dependencies: dependencies,
            onToggle: playback.toggle,
            onMove: { move($0, in: shorts) },
            onChannel: { openChannel(short.uploaderURL) },
            onComments: feed.hidesComments ? nil : { commented = short }
          )
          .containerRelativeFrame([.horizontal, .vertical])
          .scrollTransition(.interactive, axis: .vertical) { [reduceMotion] page, phase in
            page
              .scaleEffect(reduceMotion ? 1 : 1 - abs(phase.value) * 0.08)
              .opacity(1 - abs(phase.value) * 0.5)
          }
        }
      }
      .scrollTargetLayout()
    }
    .scrollTargetBehavior(.paging)
    .scrollPosition(id: $currentID)
    .scrollIndicators(.hidden)
    .ignoresSafeArea()
    .background { keyboardShortcuts(shorts) }
    .onChange(of: currentID) { showCurrent() }
    .onChange(of: shorts.map(\.id)) { _, ids in
      if let currentID, !ids.contains(currentID) { self.currentID = ids.first }
    }
  }

  private func keyboardShortcuts(_ shorts: [LiveVideoItem]) -> some View {
    LiveKeyCommands(commands: [
      LiveKeyCommand(key: UIKeyCommand.inputDownArrow, title: String(localized: "Next Short")) { move(1, in: shorts) },
      LiveKeyCommand(key: UIKeyCommand.inputUpArrow, title: String(localized: "Previous Short")) { move(-1, in: shorts) },
      LiveKeyCommand(key: " ", title: String(localized: "Play or pause")) { playback.toggle() },
      LiveKeyCommand(key: UIKeyCommand.inputEscape, title: String(localized: "Close")) { dismiss() },
    ])
    .accessibilityHidden(true)
  }

  private func move(_ step: Int, in shorts: [LiveVideoItem]) {
    guard let index = shorts.firstIndex(where: { $0.id == currentID }), shorts.indices.contains(index + step) else { return }
    withAnimation(LiveMotion.natural.current) { currentID = shorts[index + step].id }
  }

  private func showCurrent() {
    let shorts = dependencies.hiddenVideos.visible(feed.shorts)
    guard let index = shorts.firstIndex(where: { $0.id == currentID }) else { return }
    let next = shorts.indices.contains(index + 1) ? shorts[index + 1] : nil
    playback.show(shorts[index], next: next)
    Task { await feed.loadMoreIfNeeded(after: shorts[index]) }
  }

  private func openChannel(_ url: String) {
    guard !url.isEmpty else { return }
    commented = nil
    channelURL = url
  }
}
