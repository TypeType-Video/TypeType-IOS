import SwiftUI

struct LiveHistoryRow: View {
  let item: LiveHistoryItem
  let dependencies: AppDependencies
  let onRemove: () -> Void
  @State private var confirmsRemoval = false

  var body: some View {
    LiveVideoCard(
      video: item.video,
      format: .row,
      note: item.watchedAt > 0 ? item.watchedDate.formatted(date: .omitted, time: .shortened) : "",
      progress: item.progressFraction,
      deArrowStore: dependencies.deArrowStore,
      onChannel: { dependencies.openChannel(item.channelURL) },
      action: { dependencies.playbackCoordinator.open(item.video) }
    )
    .liveVideoQuickActions(
      video: item.video,
      dependencies: dependencies,
      onOpenChannel: { dependencies.openChannel(item.channelURL) },
      removal: LiveVideoRemoval(title: "Remove from history") { confirmsRemoval = true }
    )
    .liveConfirmPopover(isPresented: $confirmsRemoval, title: "Remove from history?", confirmTitle: "Remove") {
      confirmsRemoval = false
      onRemove()
    }
    .accessibilityIdentifier("live.library.history.row")
  }
}

// The days of the history, newest first, in one column on a phone and several on a wide screen.
struct LiveHistoryDays: View {
  @ObservedObject var viewModel: LiveHistoryViewModel
  let dependencies: AppDependencies
  var isUnderHeading = false

  var body: some View {
    LazyVGrid(
      columns: [GridItem(.adaptive(minimum: 300, maximum: 520), spacing: LiveSpace.wide, alignment: .top)],
      alignment: .leading, spacing: LiveSpace.regular
    ) {
      ForEach(LiveHistoryDay.days(of: viewModel.items)) { day in
        Section {
          ForEach(day.items) { item in
            LiveHistoryRow(item: item, dependencies: dependencies) { Task { await viewModel.remove(item) } }
          }
        } header: {
          Text(verbatim: day.title())
            .liveText(isUnderHeading ? .title : .section)
            .foregroundStyle(isUnderHeading ? .secondary : .primary)
            .accessibilityAddTraits(.isHeader)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, LiveSpace.tight)
        }
      }
      LiveIncrementalLoadingTrigger(
        canLoadMore: viewModel.canLoadMore,
        isLoading: viewModel.isLoadingMore,
        hasFailed: viewModel.moreFailed,
        label: "Loading more history",
        identifier: "live.history.loading-more",
        retry: { Task { await viewModel.loadMore(retrying: true) } }
      ) {
        Task { await viewModel.loadMore() }
      }
    }
  }
}
