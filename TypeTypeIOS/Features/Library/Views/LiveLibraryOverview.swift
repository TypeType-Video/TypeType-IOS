import SwiftUI

// The sections are small doors at the top; the days of the history fill the page.
struct LiveLibraryOverview: View {
  let dependencies: AppDependencies
  @ObservedObject var history: LiveHistoryViewModel
  let sections: [LiveLibrarySection]
  let count: (LiveLibrarySection) -> Int?
  @Binding var isPastHeading: Bool
  let onOpen: (LiveLibrarySection) -> Void
  @Environment(\.liveOpenTab) private var openTab
  @ScaledMetric(relativeTo: .subheadline) private var tileWidth = 150.0

  private var showsHistory: Bool { sections.contains(.history) }
  private var doors: [LiveLibrarySection] { sections.filter { $0 != .history } }

  var body: some View {
    ScrollView {
      // A plain stack: a lazy list inside a lazy stack can lay itself out without end and freeze the page.
      VStack(alignment: .leading, spacing: LiveSpace.wide) {
        LivePageHeading(title: "Library", hasChoices: false, isPast: $isPastHeading) { EmptyView() }
        if !doors.isEmpty {
          LazyVGrid(columns: [GridItem(.adaptive(minimum: tileWidth), spacing: LiveSpace.tight)], spacing: LiveSpace.tight) {
            ForEach(doors) { section in
              LiveLibraryTile(section: section, count: count(section)) { onOpen(section) }
            }
          }
        }
        if showsHistory { historySection }
      }
      .padding(.horizontal, LiveSpace.regular)
      .padding(.bottom, LiveSpace.wide)
    }
    .background(LiveThemeBackground().ignoresSafeArea())
    .refreshable { await Task { if showsHistory { await history.reload() } }.value }
    .task(id: showsHistory) { if showsHistory { await history.prepare() } }
    .accessibilityIdentifier("live.library.overview")
  }

  @ViewBuilder private var historySection: some View {
    VStack(alignment: .leading, spacing: LiveSpace.tight) {
      Button { onOpen(.history) } label: {
        LiveValueRow {
          HStack(spacing: LiveSpace.tight) {
            Text("History").liveText(.section)
            Image(systemName: "chevron.right").liveText(.title).foregroundStyle(Color.secondary)
          }
        } value: {
          if let count = count(.history) {
            Text("\(count) plays").liveText(.detail).monospacedDigit().foregroundStyle(Color.secondary)
          }
        }
        .foregroundStyle(Color.primary)
        .frame(minHeight: LiveTarget.minimum)
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityAddTraits(.isHeader)
      .accessibilityHint("Opens the history, with its search and dates")
      .accessibilityIdentifier("live.library.history")
      historyDays
    }
  }

  @ViewBuilder private var historyDays: some View {
    switch history.state {
    case .idle, .loading:
      TypeTypeSkeletonList(layout: .rows, count: 4, scrolls: false) { Task { await history.reload() } }
    case let .failed(message):
      LivePageNotice.failure("History unavailable", message: message) { Task { await history.reload() } }
    case .loaded:
      if history.items.isEmpty {
        LivePageNotice(
          .empty, title: "No watch history", message: Text("Videos you watch will appear here."),
          actionTitle: "Find a video"
        ) { openTab?(.home) }
      } else {
        LiveHistoryDays(viewModel: history, dependencies: dependencies, isUnderHeading: true)
      }
    }
  }
}
