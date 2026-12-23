import SwiftUI

extension LiveCommentsSectionView {
  var searchField: some View {
    HStack(spacing: LiveSpace.tight) {
      Image(systemName: "magnifyingglass")
        .foregroundStyle(.secondary)
        .accessibilityHidden(true)
      TextField("Search comments", text: $search.query)
        .submitLabel(.search)
        .autocorrectionDisabled()
        .onSubmit { Task { await search.search() } }
        .accessibilityIdentifier("live.comments.search")
      if !search.query.isEmpty || search.isActive {
        Button {
          search.clear()
        } label: {
          Image(systemName: "xmark.circle.fill")
            .foregroundStyle(.secondary)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Clear the comment search")
      }
    }
    .padding(.horizontal, LiveSpace.small)
    .padding(.vertical, LiveSpace.tight)
    .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous))
  }

  @ViewBuilder
  var searchResults: some View {
    switch search.state {
    case .idle:
      EmptyView()
    case .searching:
      ProgressView()
        .frame(maxWidth: .infinity)
        .accessibilityLabel("Searching the comments")
    case .empty:
      Text("No comment matches this search.")
        .foregroundStyle(.secondary)
    case let .failed(message):
      Text(message)
        .foregroundStyle(.secondary)
    case .results:
      rows(
        search.results, canLoadMore: search.canLoadMore, isLoading: search.isLoadingMore, hasFailed: search.moreFailed
      ) { retrying in
        Task { await search.loadMore(retrying: retrying) }
      }
    }
  }

  var commentList: some View {
    rows(
      viewModel.comments, canLoadMore: viewModel.canLoadMore, isLoading: viewModel.isLoadingMore,
      hasFailed: viewModel.moreFailed
    ) { retrying in
      Task { await viewModel.loadMore(retrying: retrying) }
    }
  }

  // A plain stack: a lazy one rebuilds rows of different heights on the way back up and the page jumps.
  private func rows(
    _ comments: [LiveCommentItem],
    canLoadMore: Bool,
    isLoading: Bool,
    hasFailed: Bool,
    loadMore: @escaping (_ retrying: Bool) -> Void
  ) -> some View {
    VStack(alignment: .leading, spacing: LiveSpace.regular) {
      ForEach(comments) { comment in
        LiveCommentRow(
          comment: comment,
          threads: session.threads,
          voice: session.voice,
          translations: viewModel.translations,
          animatesGIFs: session.animatesGIFs,
          onChannel: onChannel,
          onSeekTimestamp: onSeekTimestamp,
          onOpenURL: onOpenURL
        )
        Divider()
      }
      LiveIncrementalLoadingTrigger(
        canLoadMore: canLoadMore,
        isLoading: isLoading,
        hasFailed: hasFailed,
        label: "Loading more comments",
        identifier: "live.comments.loading-more",
        retry: { loadMore(true) },
        action: { loadMore(false) }
      )
    }
  }
}
