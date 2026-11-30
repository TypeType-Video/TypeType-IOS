import SwiftUI

extension LiveSubscriptionsView {
  var videoFeed: some View {
    Group {
      if viewModel.visibleVideos.isEmpty {
        ContentUnavailableView(
          "No subscription videos",
          systemImage: "bell.slash",
          description: Text("Subscribe to a channel to build this feed.")
        ).liveThemedEmptyState()
      } else {
        ScrollView {
          LazyVGrid(columns: columns, alignment: .leading, spacing: 24) {
            ForEach(viewModel.visibleVideos) { video in
              LiveVideoCard(
                video: video,
                deArrowStore:
                  coordinator.dependencies.deArrowStore,
                onChannel: {
                  guard !video.uploaderURL.isEmpty else { return }
                  selectedVideoChannelURL = video.uploaderURL
                },
                action: { selectedVideo = video }
              )
              .liveVideoQuickActions(
                video: video,
                dependencies: coordinator.dependencies,
                onOpenChannel: {
                  guard !video.uploaderURL.isEmpty else { return }
                  selectedVideoChannelURL = video.uploaderURL
                }
              )
            }
            LiveIncrementalLoadingTrigger(
              canLoadMore: viewModel.canLoadMore,
              isLoading: viewModel.isLoadingMore,
              label: "Loading more subscriptions",
              identifier: "live.subscriptions.loading-more"
            ) {
              Task { await viewModel.loadMore() }
            }
          }
          .padding(16)
        }
        .refreshable { await viewModel.reload() }
      }
    }
    .background(LiveThemeBackground().ignoresSafeArea())
    .accessibilityIdentifier("live.subscriptions.videos")
  }
}
