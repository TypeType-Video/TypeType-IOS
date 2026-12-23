import SwiftUI

struct LiveTwitchDestination: View {
  let route: LiveTwitchRoute
  let service: LiveTwitchServiceProtocol
  @Environment(\.liveTwitchAccount) private var account

  var body: some View {
    page.liveRoutes()
  }

  @ViewBuilder private var page: some View {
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
