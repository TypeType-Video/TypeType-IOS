import SwiftUI

extension LiveTwitchView {
  func reloadFollowed() async {
    if let account { await followed.load(account) }
  }

  func reloadUnfinished() async {
    if let history { await unfinished.load(history, thresholdPercent: watchProgress.thresholdPercent) }
  }

  private var spotlight: LiveTwitchSpotlight {
    LiveTwitchSpotlight(followed: followed.live)
  }

  @ViewBuilder var home: some View {
    // One sentence when nothing came at all, not one per list.
    if case let .failed(message) = streams.state, followed.isEmpty, games.items.isEmpty {
      LivePageNotice.failure("Live unavailable", message: message) { Task { await reloadAll() } }
        .padding(.top, LiveSpace.section)
    } else {
      shelves
    }
  }

  func reloadAll() async {
    async let categories: Void = games.reload()
    async let lives: Void = streams.reload()
    async let follows: Void = reloadFollowed()
    async let started: Void = reloadUnfinished()
    _ = await (categories, lives, follows, started)
  }

  private var shelves: some View {
    VStack(alignment: .leading, spacing: LiveSpace.wide) {
      LiveTwitchFollowedChannels(model: followed)
      LiveTwitchLiveNow(spotlight: spotlight)
      LiveTwitchUnfinished(items: unfinished.items)
      LiveTwitchFollowedVideos(videos: followed.videos)
      categories
      VStack(alignment: .leading, spacing: LiveSpace.small) {
        HStack(alignment: .firstTextBaseline) {
          Text("Popular lives").livePageSectionTitle()
          Spacer()
          LiveTwitchLanguageButton()
        }
        LiveTwitchStreamGrid(
          list: streams,
          empty: LiveTwitchStreamsView.emptyText(languages),
          identifier: "live.twitch.streams.more",
          excludedID: spotlight.stream?.id
        )
      }
    }
  }

  @ViewBuilder
  private var categories: some View {
    if !games.items.isEmpty {
      VStack(alignment: .leading, spacing: LiveSpace.small) {
        Text("Categories").livePageSectionTitle()
        ScrollView(.horizontal, showsIndicators: false) {
          LazyHStack(alignment: .top, spacing: LiveSpace.small) {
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
