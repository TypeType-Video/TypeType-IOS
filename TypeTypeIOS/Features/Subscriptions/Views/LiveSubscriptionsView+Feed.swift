import SwiftUI

extension LiveSubscriptionsView {
  var feed: some View {
    LiveHiddenVideosReader(dependencies.hiddenVideos) { hidden in
      let videos = hidden.visible(viewModel.visibleVideos, in: .subscriptions)
      LiveFeedNewsScroll(viewModel: viewModel, hidden: dependencies.hiddenVideos) {
        // A plain stack: a lazy list inside a lazy stack can lay itself out without end and freeze the page.
        VStack(alignment: .leading, spacing: LiveSpace.wide) {
          heading
          let channels = recentChannels
          if !channels.isEmpty { channelsRow(channels) }
          if videos.isEmpty { nothing } else { days(videos) }
        }
        .padding(.horizontal, LiveSpace.regular)
        .padding(.bottom, LiveSpace.wide)
      }
      .refreshable { await Task { await viewModel.reload() }.value }
    }
    .background(LiveThemeBackground().ignoresSafeArea())
  }

  private var heading: some View {
    LivePageHeading(
      title: "Subscriptions", value: Text(verbatim: viewModel.filterLabel), hasChoices: true, isPast: $isPastHeading
    ) {
      LiveSubscriptionFilterChoices(viewModel: viewModel)
    }
    .accessibilityIdentifier("live.subscriptions.filter")
    .overlay(alignment: .bottomLeading) {
      if viewModel.filter != .all {
        Text(verbatim: viewModel.filterLabel).liveText(.text).foregroundStyle(.secondary).offset(y: LiveSpace.regular)
      }
    }
  }

  private var recentChannels: [LiveRecentChannel] {
    guard viewModel.filter != .shorts else { return [] }
    let progress = viewModel.watchProgress
    return LiveRecentChannel.channels(in: viewModel.videos, subscriptions: viewModel.channels) { video in
      progress?.fraction(forVideoID: video.canonicalID) != nil
    }
  }

  private func channelsRow(_ channels: [LiveRecentChannel]) -> some View {
    LiveRecentChannelsRow(channels: channels, onAll: { destination = .channels }) {
      dependencies.openChannel($0.channelURL)
    }
  }

  @ViewBuilder private var nothing: some View {
    if !viewModel.videos.isEmpty, viewModel.visibleVideos.isEmpty, viewModel.hidesWatched == true {
      LivePageNotice(
        .empty, title: "All caught up", message: Text("You watched every video loaded here."),
        actionTitle: "Show watched videos"
      ) { Task { await viewModel.setHidesWatched(false) } }
      loading
    } else {
      LivePageNotice(
        .empty, title: "No subscription videos", message: Text("Subscribe to a channel to build this feed."),
        actionTitle: "Find a channel"
      ) { openTab?(.search) }
    }
  }

  @ViewBuilder private func days(_ videos: [LiveVideoItem]) -> some View {
    LazyVGrid(
      columns: [GridItem(.adaptive(minimum: 300, maximum: 520), spacing: LiveSpace.wide, alignment: .top)],
      alignment: .leading, spacing: isCompact ? LiveSpace.regular : LiveSpace.wide
    ) {
      ForEach(LiveSubscriptionDay.days(of: videos)) { day in
        Section {
          ForEach(day.videos, content: card)
        } header: {
          Text(verbatim: day.title())
            .livePageSectionTitle()
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, isCompact ? 0 : -LiveSpace.tight)
        }
      }
    }
    loading
  }

  @ViewBuilder private var loading: some View {
    LiveIncrementalLoadingTrigger(
      canLoadMore: viewModel.canLoadMore && !viewModel.autoLoadPaused,
      isLoading: viewModel.isLoadingMore,
      hasFailed: viewModel.moreFailed,
      label: "Loading more subscriptions",
      identifier: "live.subscriptions.loading-more",
      retry: { Task { await viewModel.loadMore(retrying: true) } }
    ) {
      Task { await viewModel.loadMore() }
    }
    if viewModel.autoLoadPaused {
      Button("Load more") { Task { await viewModel.resumeLoading() } }
        .buttonStyle(.bordered)
        .frame(maxWidth: .infinity)
        .accessibilityIdentifier("live.subscriptions.load-more")
    }
  }

  private func card(_ video: LiveVideoItem) -> some View {
    LiveVideoCard(
      video: video, format: isCompact ? .row : .large, deArrowStore: dependencies.deArrowStore,
      onChannel: { dependencies.openChannel(video.uploaderURL) }, action: { open(video) }
    )
    .liveVideoQuickActions(
      video: video,
      dependencies: dependencies,
      onOpenChannel: { dependencies.openChannel(video.uploaderURL) },
      removal: LiveVideoRemoval(title: "Hide from Subscriptions", systemImage: "eye.slash", role: nil) {
        dependencies.videoHider.hide(video, from: .subscriptions, toasts: dependencies.toasts)
      }
    )
  }
}
