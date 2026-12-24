import SwiftUI

extension LiveChannelView {
  var content: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: LiveSpace.regular) {
        header
        LiveChannelTabs(viewModel: viewModel)
          .liveSticksToTop(gutter: LiveSpace.regular)
          .zIndex(1)
        if showsPodcasts { podcasts }
        section
      }
      .padding(.horizontal, LiveSpace.regular)
      .padding(.bottom, LiveSpace.wide)
    }
    .background(LiveThemeBackground().ignoresSafeArea())
    .refreshable { await reload() }
  }

  @ViewBuilder private var header: some View {
    if let channel = viewModel.channel {
      VStack(alignment: .leading, spacing: LiveSpace.small) {
        if !channel.bannerURL.isEmpty {
          LiveChannelBanner(url: channel.banner)
            .padding(.horizontal, -LiveSpace.regular)
            .padding(.bottom, -LiveSpace.section)
        }
        LiveChannelHeaderView(channel: channel, viewModel: viewModel)
        if managesFamilyList, let service = dependencies.allowedChannelsService {
          LiveChannelFamilyButton(
            channelURL: viewModel.channelURL, name: channel.name, avatarURL: channel.avatarURL, service: service
          )
        }
      }
      .background(alignment: .top) { LiveChannelLight(url: channel.bannerURL.isEmpty ? channel.avatar : channel.banner) }
      .onGeometryChange(for: Bool.self) {
        $0.frame(in: .scrollView(axis: .vertical)).maxY < LiveTarget.minimum
      } action: { isPastHeader = $0 }
    }
  }

  private var showsPodcasts: Bool { viewModel.selectedTab == .playlists && !viewModel.podcasts.isEmpty }

  private var podcasts: some View {
    LiveChannelPodcastsView(
      podcasts: viewModel.podcasts,
      isLoading: viewModel.isLoadingPodcasts,
      canLoadMore: viewModel.canLoadMorePodcasts,
      hasFailed: viewModel.morePodcastsFailed,
      onSelect: { selectedPodcast = $0 },
      onLoadMore: { retrying in Task { await viewModel.loadMorePodcasts(retrying: retrying) } }
    )
  }

  private func reload() async {
    if viewModel.selectedTab.listsPlaylists {
      await viewModel.loadPlaylists()
    } else {
      await viewModel.reloadChannel()
    }
  }

  @ViewBuilder private var section: some View {
    if viewModel.selectedTab == .posts {
      LiveChannelPostsView(
        channelURL: viewModel.channelURL, service: viewModel.channelService, onOpenURL: { dependencies.linkRouter.open($0) }
      )
    } else {
      switch viewModel.state {
      case .idle, .loading:
        TypeTypeSkeletonList(layout: .rows, count: 5, scrolls: false) { Task { await reload() } }
      case let .failed(message):
        LivePageNotice.failure("Channel unavailable", message: message) { Task { await reload() } }
      case .empty where showsPodcasts:
        EmptyView()
      case .empty:
        LivePageNotice(
          .empty, title: viewModel.selectedTab == .playlists ? "No playlists" : viewModel.selectedTab == .courses ? "No courses" : "No videos",
          message: Text("This channel has no content in the selected section.")
        )
      case .loaded:
        if viewModel.selectedTab == .about { about } else { list }
      }
    }
  }

  @ViewBuilder private var list: some View {
    Group {
      if viewModel.selectedTab.listsPlaylists {
        LazyVGrid(
          columns: [GridItem(.adaptive(minimum: 150, maximum: 230), spacing: LiveSpace.regular, alignment: .top)],
          alignment: .leading, spacing: LiveSpace.wide
        ) { ForEach(viewModel.playlists, content: playlist) }
      } else {
        LazyVGrid(
          columns: [GridItem(.adaptive(minimum: 300, maximum: 520), spacing: LiveSpace.wide, alignment: .top)],
          alignment: .leading, spacing: LiveSpace.regular
        ) {
          LiveHiddenVideosReader(dependencies.hiddenVideos) { hidden in
            ForEach(hidden.visible(viewModel.videos), content: video)
          }
        }
      }
    }
    LazyVStack {
      LiveIncrementalLoadingTrigger(
        canLoadMore: viewModel.canLoadMore,
        isLoading: viewModel.isLoadingMore,
        hasFailed: viewModel.moreFailed,
        label: "Loading more channel content",
        identifier: "live.channel.loading-more",
        retry: { Task { await viewModel.loadMore(retrying: true) } }
      ) {
        Task { await viewModel.loadMore() }
      }
    }
  }

  private func video(_ video: LiveVideoItem) -> some View {
    LiveVideoCard(video: video, format: .row, showsChannel: false, deArrowStore: dependencies.deArrowStore) {
      dependencies.playbackCoordinator.open(video)
    }
    .liveVideoQuickActions(video: video, dependencies: dependencies)
  }

  private func playlist(_ playlist: LivePlaylistResult) -> some View {
    LivePlaylistCard(
      title: playlist.title, cover: playlist.thumbnail, count: Int(playlist.streamCount), identifier: "live.channel.playlist"
    ) { dependencies.linkRouter.show(.playlist(playlist)) }
  }
}
