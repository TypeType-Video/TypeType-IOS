import SwiftUI

struct LiveTwitchFollowedChannels: View {
  @ObservedObject var model: LiveTwitchFollowedModel
  @Environment(\.liveTwitchAccount) private var account
  @Environment(\.liveTwitchPlay) private var play

  var body: some View {
    VStack(alignment: .leading, spacing: LiveSpace.regular) {
      if let failure = model.failure {
        LiveTwitchRefreshFailure(message: failure)
      }
      if model.needsRelink {
        LiveTwitchLinkCard(
          title: "Link your Twitch account again",
          message: "Twitch no longer accepts the linked account. Link it again in Linked accounts.",
          systemImage: "exclamationmark.triangle.fill", tint: .orange
        )
        .accessibilityIdentifier("live.twitch.relink")
      } else if model.linked == true {
        if !model.channels.isEmpty { channels }
      } else if model.linked == false {
        LiveTwitchLinkCard(
          title: "Link a Twitch account",
          message: "To chat, vote in polls and follow channels with your Twitch account."
        )
        .accessibilityIdentifier("live.twitch.link-account")
      }
    }
    .task {
      if let account { await model.load(account) }
    }
  }

  private var channels: some View {
    ScrollView(.horizontal, showsIndicators: false) {
      LazyHStack(spacing: LiveSpace.small) {
        ForEach(channelsLiveFirst, id: \.user.login) { user, isLive in
          channel(user, isLive: isLive)
        }
      }
    }
    .scrollClipDisabled()
    .accessibilityLabel("Channels you follow")
    .accessibilityIdentifier("live.twitch.channels")
  }

  // A channel that is on air is one touch away; its page stays under a long press.
  @ViewBuilder private func channel(_ user: LiveTwitchUser, isLive: Bool) -> some View {
    let label = LiveChannelRingLabel(
      name: user.displayName, url: LiveImageURLResolver.resolve(user.avatarURL), ring: isLive ? .live : .none
    )
    if let stream = model.live.first(where: { $0.user.login == user.login }) {
      Button { play(LiveTwitchPlayback.item(live: stream)) } label: { label }
        .buttonStyle(.plain)
        .accessibilityHint(Text("Plays the live."))
        .contextMenu {
          NavigationLink(value: LiveTwitchRoute.channel(user.login)) {
            Label("Open channel", systemImage: "person.crop.circle")
          }
          .tint(.primary)
        }
    } else {
      NavigationLink(value: LiveTwitchRoute.channel(user.login)) { label }.buttonStyle(.plain)
    }
  }

  // Live channels first, the rest keep the server order.
  private var channelsLiveFirst: [(user: LiveTwitchUser, isLive: Bool)] {
    let live = Set(model.live.map(\.user.login))
    let channels = model.channels.map { (user: $0, isLive: live.contains($0.login)) }
    return channels.filter(\.isLive) + channels.filter { !$0.isLive }
  }
}

struct LiveTwitchFollowedVideos: View {
  let videos: [LiveTwitchVideo]
  @Environment(\.liveTwitchPlay) private var play

  var body: some View {
    if !videos.isEmpty {
      VStack(alignment: .leading, spacing: LiveSpace.small) {
        Text("Past broadcasts").livePageSectionTitle()
        ScrollView(.horizontal, showsIndicators: false) {
          LazyHStack(alignment: .top, spacing: LiveSpace.small) {
            ForEach(videos) { video in
              Button { play(LiveTwitchPlayback.item(video: video)) } label: { card(video) }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: "\(video.owner.name): \(video.title)"))
            }
          }
        }
        .scrollClipDisabled()
      }
    }
  }

  private func card(_ video: LiveTwitchVideo) -> some View {
    VStack(alignment: .leading, spacing: LiveSpace.tight) {
      LiveTwitchThumbnail(url: video.previewURL) { EmptyView() } trailing: {
        LiveThumbnailBadge(text: Text(verbatim: LiveTwitchFormat.clock(TimeInterval(video.lengthSeconds))))
      }
      Text(verbatim: video.title).liveText(.strong).lineLimit(2).multilineTextAlignment(.leading)
      Text(verbatim: video.owner.name).liveText(.detail).foregroundStyle(.secondary)
    }
    .frame(width: LiveVideoCardMetrics.smallCard, alignment: .leading)
  }
}
