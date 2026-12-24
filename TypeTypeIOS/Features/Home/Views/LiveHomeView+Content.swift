import SwiftUI

extension LiveHomeView {
  @ViewBuilder
  var content: some View {
    switch viewModel.state {
    case .idle, .loading:
      VStack(spacing: LiveSpace.tight) {
        heading.padding(.horizontal, LiveSpace.regular)
        TypeTypeSkeletonList(layout: .cards) { Task { await viewModel.reload() } }
          .accessibilityIdentifier("live.home.loading")
      }
      .background(LiveThemeBackground().ignoresSafeArea())
    case .empty:
      LiveHeadedNotice(refresh: refresh) { heading } notice: { emptyView }
    case let .failed(message):
      LiveHeadedNotice(refresh: refresh) { heading } notice: {
        LivePageNotice.failure("Recommendations unavailable", message: message) { reload() }
          .accessibilityIdentifier("live.home.error")
      }
    case .loaded:
      feed
    }
  }

  var feed: some View {
    ScrollViewReader { reader in
      ScrollView {
        // A plain stack: a lazy list inside a lazy stack can lay itself out without end and freeze the page.
        VStack(alignment: .leading, spacing: LiveSpace.wide) {
          heading
            .id(Self.top)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { headingHeight = $0 }
          resumeSection
          if viewModel.showsRecommendations {
            recommendationsSection
          } else {
            shortsShelf
          }
        }
        .padding(.horizontal, LiveSpace.regular)
        .padding(.bottom, LiveSpace.wide)
      }
      .background(LiveThemeBackground().ignoresSafeArea())
      .accessibilityIdentifier("live.home.feed")
      .refreshable { await refresh() }
      // Under the name while it shows: over it, the button would hide the choices of the page.
      .overlay(alignment: .top) {
        LiveNewVideosNotice(title: hasNewVideos ? String(localized: "New videos") : nil) {
          withAnimation(LiveMotion.ample.current) { reader.scrollTo(Self.top, anchor: .top) }
          reload()
        }
        .padding(.top, isPastHeading ? 0 : headingHeight)
        .liveMotion(.quick, value: isPastHeading)
      }
    }
  }

  static let top = "live.home.top"

  // The unread count is already polled for the bell: one more unread video means there is something new to load.
  private var hasNewVideos: Bool {
    let unread = notificationCenter.unreadCount
    return unread > (knownUnreadCount ?? notificationCenter.firstCount ?? unread)
  }

  func reload() {
    Task { await refresh() }
  }

  private func refresh() async {
    knownUnreadCount = notificationCenter.unreadCount
    pageFeedback.reset()
    async let shorts: Void = shortsFeed.reload()
    await viewModel.reload()
    await shorts
  }

  func unfinished(_ hidden: LiveHiddenVideos) -> [LiveHistoryItem] {
    guard viewModel.showsContinueWatching else { return [] }
    return viewModel.continueWatching.filter {
      !hidden.hides($0.video) && !hidden.isHidden($0.video, in: .continueWatching)
    }
  }

  // The page already knows where the video stopped: it starts there without asking again.
  private func resume(_ item: LiveHistoryItem) {
    let playback = coordinator.dependencies.playbackCoordinator
    let isPlaying = playback.currentVideo?.url == item.url
    playback.open(item.video, at: isPlaying ? nil : TimeInterval(item.progress))
  }

  private var resumeSection: some View {
    LiveHiddenVideosReader(coordinator.dependencies.hiddenVideos) { hidden in
      let items = unfinished(hidden)
      if !items.isEmpty {
        LiveResumeSection(
          items: items,
          dependencies: coordinator.dependencies,
          onSelect: resume,
          onChannel: { openChannel($0.channelURL) },
          onHide: { item in
            let dependencies = coordinator.dependencies
            dependencies.videoHider.hide(item.video, from: .continueWatching, toasts: dependencies.toasts)
          }
        )
      }
    }
  }

  var shortsShelf: some View {
    LiveHiddenVideosReader(coordinator.dependencies.hiddenVideos) { hidden in
      let shorts = hidden.visible(shortsFeed.shorts)
      if !shorts.isEmpty {
        LiveShortsShelf(shorts: shorts, deArrowStore: coordinator.dependencies.deArrowStore) { selectedShort = $0 }
      }
    }
  }

  private var emptyView: some View {
    LivePageNotice(
      .empty,
      title: "No recommendations yet",
      message: Text(
        viewModel.showsRecommendations || viewModel.showsContinueWatching
          ? "TypeType will personalize this page as this account watches videos."
          : "Home content is hidden by your TypeType settings."
      ),
      actionTitle: "Refresh"
    ) { reload() }
      .accessibilityIdentifier("live.home.empty")
  }
}
