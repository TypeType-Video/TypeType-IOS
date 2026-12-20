import SwiftUI

struct LiveLibraryOverview: View {
  let coordinator: RootCoordinator
  @ObservedObject var history: LiveHistoryViewModel
  let sections: [LiveLibrarySection]
  let count: (LiveLibrarySection) -> Int?
  let onOpen: (LiveLibrarySection) -> Void
  @State private var selectedChannelURL: String?
  @State private var pendingRemoval: LiveHistoryItem?
  @ScaledMetric(relativeTo: .subheadline) private var tileWidth = 150.0

  private var showsHistory: Bool { sections.contains(.history) }

  var body: some View {
    ScrollView {
      LazyVStack(alignment: .leading, spacing: 14) {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: tileWidth), spacing: 12)], spacing: 12) {
          ForEach(sections) { section in
            LiveLibraryTile(section: section, count: count(section)) { onOpen(section) }
          }
        }
        if showsHistory { historyDays }
      }
      .padding(.horizontal, 16)
      .padding(.top, 8)
      .padding(.bottom, 30)
    }
    .background(LiveThemeBackground().ignoresSafeArea())
    .refreshable { await Task { if showsHistory { await history.reload() } }.value }
    .task(id: showsHistory) { if showsHistory { await history.prepare() } }
    .navigationDestination(item: $selectedChannelURL) { channelURL in
      LiveChannelView(channelURL: channelURL, dependencies: coordinator.dependencies)
    }
    .accessibilityIdentifier("live.library.overview")
  }

  @ViewBuilder
  private var historyDays: some View {
    switch history.state {
    case .idle, .loading:
      TypeTypeSkeletonList(layout: .rows, count: 4, scrolls: false)
    case let .failed(message):
      VStack(alignment: .leading, spacing: 8) {
        Text(message).foregroundStyle(.secondary)
        Button("Try again") { Task { await history.reload() } }
      }
      .font(.subheadline)
      .padding(.top, 10)
    case .loaded:
      let days = LiveHistoryDay.days(of: history.items)
      ForEach(days) { day in
        header(day, isFirst: day.id == days.first?.id)
        ForEach(day.items, content: row)
      }
      LiveIncrementalLoadingTrigger(
        canLoadMore: history.canLoadMore,
        isLoading: history.isLoadingMore,
        label: "Loading more history",
        identifier: "live.library.history.loading-more"
      ) {
        Task { await history.loadMore() }
      }
    }
  }

  private func header(_ day: LiveHistoryDay, isFirst: Bool) -> some View {
    HStack(alignment: .firstTextBaseline) {
      Text(verbatim: day.title()).livePageSectionTitle()
      Spacer(minLength: 8)
      if isFirst {
        Button("All dates") { onOpen(.history) }
          .font(.subheadline.weight(.semibold))
          .accessibilityHint("Opens the history, with its search and dates")
      }
    }
    .padding(.top, 10)
  }

  private func row(_ item: LiveHistoryItem) -> some View {
    let dependencies = coordinator.dependencies
    return LiveCompactVideoRow(
      video: item.video,
      details: [item.channelName, item.watchedAt > 0 ? item.watchedDate.formatted(date: .omitted, time: .shortened) : ""],
      progress: item.progressFraction,
      deArrowStore: dependencies.deArrowStore
    ) {
      dependencies.playbackCoordinator.open(item.video)
    }
    .liveVideoQuickActions(
      video: item.video,
      dependencies: dependencies,
      onOpenChannel: { if !item.channelURL.isEmpty { selectedChannelURL = item.channelURL } },
      removal: LiveVideoRemoval(title: "Remove from history") { pendingRemoval = item }
    )
    .liveHistoryRemoval(of: item, pending: $pendingRemoval) { item in
      Task { await history.remove(item) }
    }
    .accessibilityIdentifier("live.library.history.row")
  }
}
