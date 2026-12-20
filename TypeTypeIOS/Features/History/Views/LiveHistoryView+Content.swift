import SwiftUI

extension LiveHistoryView {
  @ViewBuilder
  var content: some View {
    switch viewModel.state {
    case .idle, .loading:
      TypeTypeSkeletonList(layout: .rows, count: 8)
    case let .failed(message):
      ContentUnavailableView {
        LiveReactionLabel("History unavailable")
      } description: {
        Text(message)
      } actions: {
        Button("Try again") {
          Task { await viewModel.reload() }
        }
      }
    case .loaded:
      loadedContent
    }
  }

  @ViewBuilder
  private var loadedContent: some View {
    if viewModel.items.isEmpty, viewModel.query.isEmpty, viewModel.filter == .all {
      LiveMascotEmptyState(
        mascot: .television,
        title: Text("No watch history"),
        description: Text("Videos you watch will appear here.")
      )
    } else if viewModel.items.isEmpty {
      VStack(spacing: 0) {
        filterBar
        ContentUnavailableView(
          "No results",
          systemImage: "clock.arrow.circlepath",
          description: Text("Try another search or date.")
        )
      }
      .liveThemedEmptyState()
    } else {
      ScrollView {
        filterBar
        LazyVGrid(columns: columns, alignment: .leading, spacing: 22) {
          ForEach(LiveHistoryDay.days(of: viewModel.items)) { day in
            Section {
              ForEach(day.items, content: card)
            } header: {
              Text(verbatim: day.title())
                .livePageSectionTitle()
                .frame(maxWidth: .infinity, alignment: .leading)
            }
          }
          LiveIncrementalLoadingTrigger(
            canLoadMore: viewModel.canLoadMore,
            isLoading: viewModel.isLoadingMore,
            label: "Loading more history",
            identifier: "live.history.loading-more"
          ) {
            Task { await viewModel.loadMore() }
          }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 30)
      }
      .refreshable { await viewModel.reload() }
      .background(LiveThemeBackground().ignoresSafeArea())
    }
  }

  private func card(_ item: LiveHistoryItem) -> some View {
    LiveHistoryCard(
      item: item,
      dependencies: coordinator.dependencies,
      onSelect: { selectedVideo = item.video },
      onChannel: {
        guard !item.channelURL.isEmpty else { return }
        selectedChannelURL = item.channelURL
      },
      removal: LiveVideoRemoval(title: "Remove from history") { pendingRemoval = item }
    )
    .liveHistoryRemoval(of: item, pending: $pendingRemoval) { item in
      Task { await viewModel.remove(item) }
    }
  }

  // The server counts every play: the same video watched twice is one card here.
  private var count: Text {
    viewModel.matchCount.map { Text("\($0) plays") } ?? Text("\(viewModel.items.count) videos")
  }

  private var filterBar: some View {
    LiveHistoryFilterBar(
      filter: viewModel.filter,
      count: count,
      onSelect: viewModel.setFilter,
      onOlder: { choosesDate = true }
    )
  }

  private var columns: [GridItem] {
    [
      GridItem(
        .adaptive(minimum: 300, maximum: 520),
        spacing: 18,
        alignment: .top
      ),
    ]
  }

  var errorBinding: Binding<Bool> {
    Binding(
      get: { viewModel.errorMessage != nil },
      set: { if !$0 { viewModel.dismissError() } }
    )
  }
}
