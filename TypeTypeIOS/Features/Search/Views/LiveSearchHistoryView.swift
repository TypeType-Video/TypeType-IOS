import SwiftUI

struct LiveSearchHistoryView: View {
  @ObservedObject var viewModel: LiveSearchViewModel
  let onSubmit: (String) -> Void
  @State private var confirmsClear = false

  var body: some View {
    Group {
      if viewModel.history.isEmpty {
        LivePageNotice(
          .empty, title: "Search TypeType", message: Text("Find videos, channels, and playlists on any service.")
        )
      } else {
        list
      }
    }
    .refreshable { await viewModel.loadHistory() }
    .accessibilityIdentifier("live.search.history")
  }

  private var list: some View {
    List {
      header
        .listRowInsets(EdgeInsets(top: LiveSpace.tight, leading: LiveSpace.regular, bottom: 0, trailing: LiveSpace.regular))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
      ForEach(Array(viewModel.history.enumerated()), id: \.element.id) { index, item in
        LiveSearchTermRow(term: item.term, icon: "clock.arrow.circlepath") {
          onSubmit(item.term)
        } onFill: {
          viewModel.query = item.term
          viewModel.queryDidChange()
        }
        .swipeActions {
          Button("Delete", role: .destructive) { Task { await viewModel.deleteHistory(item) } }
        }
        .onAppear {
          guard viewModel.canLoadMoreHistory, index >= viewModel.history.count - 3 else { return }
          Task { await viewModel.loadMoreHistory() }
        }
      }
    }
    .searchTermList()
  }

  private var header: some View {
    HStack(alignment: .firstTextBaseline) {
      Text("Recent searches").livePageSectionTitle()
      Spacer()
      Button("Clear") { confirmsClear = true }
        .liveText(.strong)
        .foregroundStyle(.secondary)
        .buttonStyle(.borderless)
        .frame(minHeight: LiveTarget.minimum)
        .accessibilityHint(Text("Removes all saved searches"))
        .alert("Clear search history?", isPresented: $confirmsClear) {
          Button("Cancel", role: .cancel) {}
          Button("Clear all", role: .destructive) { Task { await viewModel.clearHistory() } }
        } message: {
          Text("This removes all saved searches from your account.")
        }
    }
  }
}
