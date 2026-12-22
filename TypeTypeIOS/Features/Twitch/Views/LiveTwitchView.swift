import SwiftUI

struct LiveTwitchView: View {
  let service: LiveTwitchServiceProtocol
  @StateObject private var games: LiveTwitchPagedList<LiveTwitchGame>
  @StateObject private var streams: LiveTwitchPagedList<LiveTwitchStream>
  @StateObject private var followed = LiveTwitchFollowedModel()
  @Environment(\.liveTwitchAccount) private var account
  @State private var path = NavigationPath()
  @State private var query = ""
  @State private var submittedQuery = ""
  @AppStorage(LiveTwitchLanguages.storageKey) private var languages = ""

  init(service: LiveTwitchServiceProtocol) {
    self.service = service
    _games = StateObject(wrappedValue: LiveTwitchPagedList { try await service.games(after: $0) })
    _streams = StateObject(wrappedValue: LiveTwitchPagedList {
      try await service.streams(after: $0, language: LiveTwitchLanguages.current)
    })
  }

  var body: some View {
    NavigationStack(path: $path) {
      ScrollView {
        Group {
          if submittedQuery.isEmpty {
            home
          } else {
            LiveTwitchSearchResults(service: service, query: submittedQuery)
              .id(submittedQuery)
          }
        }
        .padding(.horizontal)
        .padding(.bottom, 24)
      }
      .background(LiveThemeBackground().ignoresSafeArea())
      .navigationTitle("Live")
      .navigationBarTitleDisplayMode(.large)
      .searchable(text: $query, prompt: Text("Search Twitch"))
      .onSubmit(of: .search) {
        submittedQuery = String(query.trimmingCharacters(in: .whitespacesAndNewlines).prefix(100))
      }
      .onChange(of: query) { _, text in
        if text.isEmpty { submittedQuery = "" }
      }
      .refreshable {
        async let categories: Void = games.reload()
        async let lives: Void = streams.reload()
        async let follows: Void = reloadFollowed()
        _ = await (categories, lives, follows)
      }
      .navigationDestination(for: LiveTwitchRoute.self) { route in
        LiveTwitchDestination(route: route, service: service)
      }
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) { LiveTwitchLanguageButton() }
      }
      .onChange(of: languages) { _, _ in Task { await streams.restart() } }
      .task {
        async let categories: Void = games.prepare()
        async let lives: Void = streams.prepare()
        _ = await (categories, lives)
      }
      .accessibilityIdentifier("live.twitch.screen")
    }
  }

  private func reloadFollowed() async {
    if let account { await followed.load(account) }
  }

  private var spotlight: LiveTwitchSpotlight {
    LiveTwitchSpotlight(
      followed: followed.live,
      followedAnswered: account == nil || followed.hasAnswered,
      popular: streams.items,
      popularAnswered: streams.state != .idle && streams.state != .loading
    )
  }

  private var home: some View {
    VStack(alignment: .leading, spacing: 28) {
      LiveTwitchFollowedChannels(model: followed)
      LiveTwitchLiveNow(spotlight: spotlight)
      LiveTwitchFollowedVideos(videos: followed.videos)
      categories
      VStack(alignment: .leading, spacing: 12) {
        Text("Popular lives").livePageSectionTitle()
        LiveTwitchStreamGrid(
          list: streams,
          empty: LiveTwitchStreamsView.emptyText(languages),
          identifier: "live.twitch.streams.more",
          excludedID: spotlight.stream?.id
        )
      }
    }
    .padding(.top, 8)
  }

  @ViewBuilder
  private var categories: some View {
    if !games.items.isEmpty {
      VStack(alignment: .leading, spacing: 12) {
        Text("Categories").livePageSectionTitle()
        ScrollView(.horizontal, showsIndicators: false) {
          LazyHStack(alignment: .top, spacing: 12) {
            ForEach(games.items.prefix(20)) { game in
              NavigationLink(value: LiveTwitchRoute.game(slug: game.slug, name: game.name)) {
                LiveTwitchGameCard(game: game)
              }
              .buttonStyle(.plain)
            }
          }
        }
        .scrollClipDisabled()
      }
    }
  }
}

struct LiveTwitchDestination: View {
  let route: LiveTwitchRoute
  let service: LiveTwitchServiceProtocol
  @Environment(\.liveTwitchAccount) private var account

  var body: some View {
    switch route {
    case let .channel(login):
      LiveTwitchChannelView(login: login, service: service)
    case let .game(slug, name):
      LiveTwitchStreamsView(title: Text(verbatim: name), identifier: "live.twitch.game.more") {
        try await service.gameStreams(slug: slug, after: $0, language: LiveTwitchLanguages.current).streams
      }
    case let .tag(tag):
      LiveTwitchStreamsView(title: Text("\(tag) lives"), identifier: "live.twitch.tag.more") {
        try await service.tagStreams(tag: tag, after: $0, language: LiveTwitchLanguages.current)
      }
    case .linkAccount:
      if let account { LiveTwitchLinkPage(service: account) }
    }
  }
}
