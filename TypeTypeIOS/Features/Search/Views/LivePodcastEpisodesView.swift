import SwiftUI

struct LivePodcastEpisodesView: View {
  let dependencies: AppDependencies
  @StateObject private var viewModel: LivePodcastEpisodesViewModel
  @State private var selectedVideo: LiveVideoItem?
  @State private var selectedChannelURL: String?

  init(
    podcast: LivePodcastItem,
    dependencies: AppDependencies
  ) {
    self.dependencies = dependencies
    _viewModel = StateObject(
      wrappedValue: LivePodcastEpisodesViewModel(
        podcast: podcast,
        service: dependencies.channelService
      )
    )
  }

  var body: some View {
    content
      .liveRoutes()
      .navigationTitle("Podcast")
      .navigationBarTitleDisplayMode(.inline)
      .onChange(of: selectedVideo) { _, video in
        guard let video else { return }
        selectedVideo = nil
        dependencies.playbackCoordinator.open(video)
      }
      .navigationDestination(item: $selectedChannelURL) { channelURL in
        LiveChannelView(
          channelURL: channelURL,
          dependencies: dependencies
        )
      }
      .task { await viewModel.prepare() }
      .accessibilityIdentifier("live.podcast-episodes.screen")
  }

  @ViewBuilder
  private var content: some View {
    switch viewModel.state {
    case .idle, .loading:
      TypeTypeSkeletonList(layout: .rows, count: 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    case let .failed(message):
      LivePageNotice.failure("Podcast unavailable", message: message) { Task { await viewModel.reload() } }
    case .empty:
      LivePageNotice(.empty, title: "No episodes", message: Text("This podcast has no published episodes."))
    case .loaded:
      loadedContent
    }
  }

  private var loadedContent: some View {
    ScrollView {
      // A plain stack: a lazy list inside a lazy stack can lay itself out without end and freeze the page.
      VStack(alignment: .leading, spacing: LiveSpace.wide) {
        header
        LazyVGrid(columns: columns, alignment: .leading, spacing: LiveSpace.regular) {
          ForEach(viewModel.episodes) { video in
            LiveVideoCard(
              video: video,
              format: .row,
              deArrowStore: dependencies.deArrowStore,
              onChannel: {
                guard !video.uploaderURL.isEmpty else { return }
                selectedChannelURL = video.uploaderURL
              },
              action: { selectedVideo = video }
            )
            .liveVideoQuickActions(
              video: video,
              dependencies: dependencies,
              onOpenChannel: {
                guard !video.uploaderURL.isEmpty else { return }
                selectedChannelURL = video.uploaderURL
              }
            )
          }
          LiveIncrementalLoadingTrigger(
            canLoadMore: viewModel.canLoadMore,
            isLoading: viewModel.isLoadingMore,
            hasFailed: viewModel.moreFailed,
            label: "Loading more podcast episodes",
            identifier: "live.podcast-episodes.loading-more",
            retry: { Task { await viewModel.loadMore(retrying: true) } }
          ) {
            Task { await viewModel.loadMore() }
          }
        }
      }
      .padding(LiveSpace.regular)
    }
    .refreshable { await viewModel.reload() }
    .background(LiveThemeBackground().ignoresSafeArea())
  }

  private var header: some View {
    HStack(alignment: .center, spacing: LiveSpace.regular) {
      LiveRemoteImage(url: URL(string: viewModel.podcast.thumbnailURL))
        .frame(width: 96, height: 96)
        .clipShape(RoundedRectangle(cornerRadius: LiveRadius.card, style: .continuous))
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: LiveSpace.hair) {
        Text(verbatim: viewModel.podcast.title)
          .liveText(.section)
          .lineLimit(3)
          .accessibilityAddTraits(.isHeader)
        Text(verbatim: viewModel.podcast.uploaderName)
          .liveText(.text)
          .foregroundStyle(.secondary)
          .lineLimit(1)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(alignment: .top) { LiveChannelLight(url: URL(string: viewModel.podcast.thumbnailURL)) }
  }

  private var columns: [GridItem] {
    [
      GridItem(
        .adaptive(minimum: 300, maximum: 520),
        spacing: LiveSpace.wide,
        alignment: .top
      ),
    ]
  }
}
