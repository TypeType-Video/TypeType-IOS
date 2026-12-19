import SwiftUI

struct LiveShortsView: View {
  @ObservedObject var feed: LiveShortsFeed
  let dependencies: AppDependencies
  @StateObject private var playback: LiveShortsPlayback
  @ObservedObject private var coordinator: LivePlaybackCoordinator
  @State private var currentID: String?
  @State private var channelURL: String?
  @State private var commented: LiveVideoItem?
  @Environment(\.scenePhase) private var scenePhase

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
    .background(Color.black.ignoresSafeArea())
    .environment(\.colorScheme, .dark)
    .navigationTitle("Shorts")
    .navigationBarTitleDisplayMode(.inline)
    .toolbarBackground(.hidden, for: .navigationBar)
    .toolbarColorScheme(.dark, for: .navigationBar)
    .toolbar(.hidden, for: .tabBar)
    .onAppear {
      coordinator.setAside(true)
      showCurrent()
    }
    .onDisappear {
      playback.stop()
      coordinator.setAside(false)
    }
    .onChange(of: scenePhase) { _, phase in
      if phase == .background { playback.pause() }
    }
    .onChange(of: coordinator.presentation) { _, presentation in
      if presentation == .expanded { playback.pause() }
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
    Group {
      Button("Next Short") { move(1, in: shorts) }.keyboardShortcut(.downArrow, modifiers: [])
      Button("Previous Short") { move(-1, in: shorts) }.keyboardShortcut(.upArrow, modifiers: [])
      Button("Play or pause") { playback.toggle() }.keyboardShortcut(.space, modifiers: [])
    }
    .opacity(0)
    .accessibilityHidden(true)
  }

  private func move(_ step: Int, in shorts: [LiveVideoItem]) {
    guard let index = shorts.firstIndex(where: { $0.id == currentID }), shorts.indices.contains(index + step) else { return }
    withAnimation(.smooth(duration: 0.3)) { currentID = shorts[index + step].id }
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
