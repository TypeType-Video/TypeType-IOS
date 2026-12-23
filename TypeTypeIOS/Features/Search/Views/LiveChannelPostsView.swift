import SwiftUI

struct LiveChannelPostsView: View {
  @StateObject private var viewModel: LiveChannelPostsViewModel
  let onOpenURL: (URL) -> Void

  init(channelURL: String, service: LiveChannelServiceProtocol, onOpenURL: @escaping (URL) -> Void) {
    _viewModel = StateObject(wrappedValue: LiveChannelPostsViewModel(channelURL: channelURL, service: service))
    self.onOpenURL = onOpenURL
  }

  var body: some View {
    content
      .task { await viewModel.load() }
      .accessibilityIdentifier("live.channel.posts")
  }

  @ViewBuilder
  private var content: some View {
    switch viewModel.state {
    case .loading:
      TypeTypeSkeletonList(layout: .cards, count: 2, scrolls: false)
    case .empty:
      LivePageNotice(.empty, title: "No posts", message: Text("This channel has not posted anything."))
    case let .failed(message):
      LivePageNotice.failure("Posts unavailable", message: message) { Task { await viewModel.load() } }
    case .loaded:
      LazyVStack(alignment: .leading, spacing: LiveSpace.small) {
        ForEach(viewModel.posts) { post in
          LiveCommunityPostCard(
            post: post,
            onOpenVideo: { link in URL(string: link).map(onOpenURL) },
            onOpenURL: onOpenURL
          )
        }
        LiveIncrementalLoadingTrigger(
          canLoadMore: viewModel.canLoadMore,
          isLoading: viewModel.isLoadingMore,
          hasFailed: viewModel.moreFailed,
          label: "Loading more posts",
          identifier: "live.channel.posts.loading-more",
          retry: { Task { await viewModel.loadMore(retrying: true) } }
        ) {
          Task { await viewModel.loadMore() }
        }
      }
    }
  }
}
