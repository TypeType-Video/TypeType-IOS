import SwiftUI

struct LiveSearchView: View {
  @ObservedObject var coordinator: RootCoordinator
  @StateObject var viewModel: LiveSearchViewModel
  @State var showsAllChannels = false
  @FocusState private var searchIsFocused: Bool

  var dependencies: AppDependencies { coordinator.dependencies }

  init(coordinator: RootCoordinator) {
    self.coordinator = coordinator
    _viewModel = StateObject(
      wrappedValue: LiveSearchViewModel(
        searchService: coordinator.dependencies.searchService,
        historyService: coordinator.dependencies.searchHistoryService,
        serviceSelection: coordinator.dependencies.serviceSelection,
        imagePipeline: coordinator.dependencies.imagePipeline,
        settingsService: coordinator.dependencies.settingsService
      )
    )
  }

  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        LiveSearchBar(viewModel: viewModel, isFocused: $searchIsFocused) {
          searchIsFocused = false
          submitSearch()
        }
        if showsSuggestions { suggestions } else { content }
      }
      .background(LiveThemeBackground().ignoresSafeArea())
      .loadsWatchProgress(viewModel.results.compactMap { if case let .video(video) = $0 { video } else { nil } })
      .liveRoutes()
      .liveClearsMiniPlayer()
      .navigationTitle("Search")
      .toolbar(.hidden, for: .navigationBar)
      .onChange(of: viewModel.query) { viewModel.queryDidChange() }
      .onChange(of: viewModel.submittedQuery) { showsAllChannels = false }
      .onChange(of: coordinator.searchTabRetaps) {
        viewModel.query = ""
        viewModel.queryDidChange()
        searchIsFocused = true
      }
    }
    .task { await viewModel.prepare() }
    .task {
      guard viewModel.submittedQuery.isEmpty else { return }
      // Asked before the field is in the window, the keyboard would not come.
      try? await Task.sleep(for: .milliseconds(60))
      searchIsFocused = true
    }
    .accessibilityIdentifier("live.search.screen")
  }

  private var showsSuggestions: Bool {
    searchIsFocused && !viewModel.query.isEmpty && !viewModel.suggestions.isEmpty
  }

  private var suggestions: some View {
    List {
      ForEach(viewModel.suggestions, id: \.self) { suggestion in
        LiveSearchTermRow(
          term: suggestion, icon: "magnifyingglass", typed: viewModel.query.trimmingCharacters(in: .whitespacesAndNewlines)
        ) {
          searchIsFocused = false
          submitSearch(suggestion)
        } onFill: {
          viewModel.query = suggestion
          viewModel.queryDidChange()
        }
      }
    }
    .searchTermList()
    .accessibilityIdentifier("live.search.suggestions")
  }
}
