import SwiftUI

extension LiveSearchView {
  @ViewBuilder
  var content: some View {
    if viewModel.submittedQuery.isEmpty {
      discovery
    } else {
      switch viewModel.state {
      case .idle:
        discovery
      case .loading:
        TypeTypeSkeletonList(layout: .rows, count: 8) { Task { await viewModel.submit(viewModel.submittedQuery) } }
          .accessibilityIdentifier("live.search.loading")
      case .empty:
        LivePageNotice(
          .empty, title: "No results", message: Text("Try fewer words, another service, or a broader filter."),
          actionTitle: "Clear search"
        ) {
          viewModel.query = ""
          viewModel.queryDidChange()
        }
        .accessibilityIdentifier("live.search.empty")
      case let .failed(message):
        LivePageNotice.failure("Search unavailable", message: message) {
          Task { await viewModel.submit(viewModel.submittedQuery) }
        }
        .accessibilityIdentifier("live.search.error")
      case .loaded:
        searchResults
      }
    }
  }

  private var discovery: some View {
    LiveSearchHistoryView(viewModel: viewModel) { submitSearch($0) }
  }
}
