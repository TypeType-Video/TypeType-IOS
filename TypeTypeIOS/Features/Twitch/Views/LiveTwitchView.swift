import SwiftUI

struct LiveTwitchView: View {
  let service: LiveTwitchServiceProtocol
  let history: LiveHistoryServiceProtocol?
  // A recording just left has a new position: the list is read again once the player is put away.
  let isWatching: Bool
  @StateObject var games: LiveTwitchPagedList<LiveTwitchGame>
  @StateObject var streams: LiveTwitchPagedList<LiveTwitchStream>
  @StateObject var followed = LiveTwitchFollowedModel()
  @StateObject var unfinished = LiveTwitchUnfinishedModel()
  @EnvironmentObject var watchProgress: LiveWatchProgressStore
  @Environment(\.liveTwitchAccount) var account
  @State private var path = NavigationPath()
  @State private var query = ""
  @State private var submittedQuery = ""
  @State private var showsSearch = false
  @State var isPastHeading = false
  @FocusState private var searchIsFocused: Bool
  @AppStorage(LiveTwitchLanguages.storageKey) var languages = ""

  init(service: LiveTwitchServiceProtocol, history: LiveHistoryServiceProtocol?, isWatching: Bool) {
    self.service = service
    self.history = history
    self.isWatching = isWatching
    _games = StateObject(wrappedValue: LiveTwitchPagedList { try await service.games(after: $0) })
    _streams = StateObject(wrappedValue: LiveTwitchPagedList {
      try await service.streams(after: $0, language: LiveTwitchLanguages.current)
    })
  }

  var body: some View {
    NavigationStack(path: $path) {
      ScrollView {
        VStack(alignment: .leading, spacing: LiveSpace.regular) {
          LivePageHeading(title: "Live", hasChoices: false, isPast: $isPastHeading) { EmptyView() }
          if showsSearch { search }
          if submittedQuery.isEmpty {
            home
          } else {
            LiveTwitchSearchResults(service: service, query: submittedQuery)
              .id(submittedQuery)
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, LiveSpace.regular)
        .padding(.bottom, LiveSpace.section)
      }
      .scrollDismissesKeyboard(.immediately)
      .liveThemedPage()
      .liveRoutes()
      .liveClearsMiniPlayer()
      .livePageBar("Live", showsTitle: isPastHeading)
      .refreshable { await reloadAll() }
      .navigationDestination(for: LiveTwitchRoute.self) { route in
        LiveTwitchDestination(route: route, service: service)
      }
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Button(action: toggleSearch) { Image(systemName: showsSearch ? "xmark" : "magnifyingglass") }
            .foregroundStyle(.primary)
            .accessibilityLabel(showsSearch ? Text("Close search") : Text("Search Twitch"))
            .accessibilityIdentifier("live.twitch.search.toggle")
        }
      }
      .onChange(of: languages) { _, _ in Task { await streams.restart() } }
      .task {
        async let categories: Void = games.prepare()
        async let lives: Void = streams.prepare()
        _ = await (categories, lives)
      }
      .task(id: isWatching) { if !isWatching { await reloadUnfinished() } }
      .accessibilityIdentifier("live.twitch.screen")
    }
  }

  private var search: some View {
    LiveSearchField(prompt: "Search Twitch", text: $query, identifier: "live.twitch.search.field", focus: $searchIsFocused) {
      submittedQuery = String(query.trimmingCharacters(in: .whitespacesAndNewlines).prefix(100))
    }
    .onAppear { searchIsFocused = true }
    .onChange(of: query) { _, text in
      if text.isEmpty { submittedQuery = "" }
    }
    .transition(.opacity.combined(with: .move(edge: .top)))
  }

  private func toggleSearch() {
    withAnimation(LiveMotion.natural.current) {
      showsSearch.toggle()
      if !showsSearch { query = ""; submittedQuery = "" }
    }
  }
}
