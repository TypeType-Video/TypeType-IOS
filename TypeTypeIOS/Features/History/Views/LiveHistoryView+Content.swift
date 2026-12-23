import SwiftUI

extension LiveHistoryView {
  @ViewBuilder
  var content: some View {
    switch viewModel.state {
    case .idle, .loading:
      TypeTypeSkeletonList(layout: .rows, count: 8) { Task { await viewModel.reload() } }
    case let .failed(message):
      LivePageNotice.failure("History unavailable", message: message) { Task { await viewModel.reload() } }
    case .loaded:
      loadedContent
    }
  }

  private var isUnfiltered: Bool { viewModel.query.isEmpty && viewModel.filter == .all }

  @ViewBuilder
  private var loadedContent: some View {
    if viewModel.items.isEmpty, isUnfiltered {
      LivePageNotice(
        .empty, title: "No watch history", message: Text("Videos you watch will appear here."),
        actionTitle: "Find a video"
      ) { openTab?(.home) }
    } else {
      ScrollView {
        VStack(spacing: LiveSpace.tight) {
          LiveSearchField(prompt: "Search your history", text: $viewModel.query, identifier: "live.history.search")
          filterBar
          if viewModel.items.isEmpty {
            LivePageNotice(.empty, title: "No results", message: Text("Try another search or date."))
              .padding(.top, LiveSpace.section)
          } else {
            LiveHistoryDays(viewModel: viewModel, dependencies: dependencies)
          }
        }
        .padding(.horizontal, LiveSpace.regular)
        .padding(.top, LiveSpace.tight)
        .padding(.bottom, LiveSpace.wide)
      }
      .scrollDismissesKeyboard(.immediately)
      .refreshable { await viewModel.reload() }
      .background(LiveThemeBackground().ignoresSafeArea())
    }
  }

  // The server counts every play: the same video watched twice is one card here.
  private var count: Text {
    viewModel.matchCount.map { Text("\($0) plays") } ?? Text("\(viewModel.items.count) videos")
  }

  private var filterBar: some View {
    HStack(spacing: LiveSpace.small) {
      count.liveText(.detail).foregroundStyle(.secondary)
      Spacer(minLength: 0)
      Menu {
        Button("All dates") { viewModel.setFilter(.all) }
        Button("Today") { viewModel.setFilter(.today) }
        Button("This week") { viewModel.setFilter(.week) }
        Button("This month") { viewModel.setFilter(.month) }
        Button("Choose a date...") { choosesDate = true }
      } label: {
        Label(viewModel.filter.title, systemImage: "calendar")
          .liveText(.strong)
          .foregroundStyle(viewModel.filter == .all ? Color.primary : palette.accent)
          .frame(minHeight: LiveTarget.minimum)
          .contentShape(Rectangle())
      }
      .accessibilityIdentifier("live.history.filter")
    }
  }
}
