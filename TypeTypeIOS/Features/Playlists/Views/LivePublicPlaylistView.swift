import SwiftUI

struct LivePublicPlaylistView: View {
  let dependencies: AppDependencies
  @StateObject var viewModel: LivePublicPlaylistViewModel
  @State private var isPastHeader = false

  init(playlist: LivePlaylistResult, dependencies: AppDependencies) {
    self.dependencies = dependencies
    _viewModel = StateObject(
      wrappedValue: LivePublicPlaylistViewModel(playlist: playlist, service: dependencies.playlistsService)
    )
  }

  var body: some View {
    content
      .liveThemedPage()
      .loadsWatchProgress(viewModel.videos)
      .liveRoutes()
      .liveAlbumBar(viewModel.playlist.title, showsTitle: isPastHeader)
      .task { await viewModel.prepare() }
      .alert("Playlist", isPresented: errorBinding) {
        Button("OK") { viewModel.dismissError() }
      } message: {
        Text(viewModel.errorMessage ?? "")
      }
      .accessibilityIdentifier("live.public-playlist.screen")
  }

  @ViewBuilder private var content: some View {
    switch viewModel.state {
    case .idle, .loading:
      TypeTypeSkeletonList(layout: .rows, count: 8) { Task { await viewModel.reload() } }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    case let .failed(message):
      LivePageNotice.failure("Playlist unavailable", message: message) { Task { await viewModel.reload() } }
    case .loaded:
      loadedContent
    }
  }

  private var loadedContent: some View {
    ScrollView {
      // A plain stack: a lazy list inside a lazy stack can lay itself out without end and freeze the page.
      VStack(alignment: .leading, spacing: LiveSpace.wide) {
        header
        if viewModel.videos.isEmpty {
          LivePageNotice(.empty, title: "No videos")
        } else {
          videos
        }
      }
      .padding(.horizontal, LiveSpace.regular)
      .padding(.bottom, LiveSpace.wide)
    }
    .refreshable { await viewModel.reload() }
    .background(LiveThemeBackground().ignoresSafeArea())
  }

  // The time of a long playlist is known once all its pages are read: until then only the count is shown.
  private var header: some View {
    LiveAlbumHeader(
      title: viewModel.playlist.title, author: viewModel.playlist.uploaderName, cover: viewModel.playlist.thumbnail,
      count: max(Int(viewModel.playlist.streamCount), viewModel.videos.count),
      seconds: viewModel.canLoadMore ? 0 : viewModel.videos.reduce(0) { $0 + max($1.duration, 0) },
      isBusy: viewModel.isPreparingPlayback,
      isPast: $isPastHeader, onPlay: { play() }, onShuffle: { Task { await shuffle() } }
    ) {
      Button { Task { await viewModel.toggleSaved() } } label: {
        LiveActionButtonLabel(
          icon: viewModel.savedID == nil ? "bookmark" : "bookmark.fill", title: nil, isActive: viewModel.savedID != nil
        )
      }
      .accessibilityLabel(viewModel.savedID == nil ? "Save" : "Saved")
      .accessibilityIdentifier("live.public-playlist.save")
    }
  }

  private var videos: some View {
    LazyVGrid(
      columns: [GridItem(.adaptive(minimum: 300, maximum: 520), spacing: LiveSpace.wide, alignment: .top)],
      alignment: .leading, spacing: LiveSpace.regular
    ) {
      LiveHiddenVideosReader(dependencies.hiddenVideos) { hidden in
        ForEach(hidden.visible(viewModel.videos), content: row)
      }
      LiveIncrementalLoadingTrigger(
        canLoadMore: viewModel.canLoadMore,
        isLoading: viewModel.isLoadingMore,
        hasFailed: viewModel.moreFailed,
        label: "Loading more playlist videos",
        identifier: "live.public-playlist.loading-more",
        retry: { Task { await viewModel.loadMore(retrying: true) } }
      ) {
        Task { await viewModel.loadMore() }
      }
    }
  }

  private func row(_ video: LiveVideoItem) -> some View {
    LiveVideoCard(
      video: video, format: .row, deArrowStore: dependencies.deArrowStore,
      onChannel: { dependencies.openChannel(video.uploaderURL) }, action: { play(from: video) }
    )
    .liveVideoQuickActions(
      video: video, dependencies: dependencies, onOpenChannel: { dependencies.openChannel(video.uploaderURL) }
    )
  }

  private var errorBinding: Binding<Bool> {
    Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.dismissError() } })
  }

  private func play(from video: LiveVideoItem? = nil) {
    let hidden = dependencies.hiddenVideos
    let first = dependencies.playbackCoordinator.startQueue(
      title: viewModel.playlist.title,
      videos: hidden.visible(viewModel.videos),
      startingAt: video,
      shuffle: false,
      more: viewModel.queueSource(keeping: hidden.visible)
    )
    if let first { dependencies.playbackCoordinator.open(first) }
  }

  private func shuffle() async {
    guard let videos = await viewModel.videosForPlayback() else { return }
    let first = dependencies.playbackCoordinator.startQueue(
      title: viewModel.playlist.title, videos: dependencies.hiddenVideos.visible(videos), shuffle: true
    )
    if let first { dependencies.playbackCoordinator.open(first) }
  }
}
