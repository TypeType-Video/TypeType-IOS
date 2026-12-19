import SwiftUI

struct LiveTwitchFollowedChannels: View {
  @ObservedObject var model: LiveTwitchFollowedModel
  @Environment(\.liveTwitchAccount) private var account

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      if let failure = model.failure, let account {
        if model.isEmpty {
          LiveTwitchMessage(text: Text(verbatim: failure), systemImage: "exclamationmark.triangle") {
            Task { await model.load(account) }
          }
        } else {
          LiveTwitchRefreshFailure(message: failure)
        }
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
      LazyHStack(spacing: 12) {
        ForEach(channelsLiveFirst, id: \.user.login) { user, isLive in
          NavigationLink(value: LiveTwitchRoute.channel(user.login)) {
            LiveChannelRingLabel(
              name: user.displayName,
              url: LiveImageURLResolver.resolve(user.avatarURL),
              ring: isLive ? .live : .none
            )
          }
          .buttonStyle(.plain)
        }
      }
    }
    .scrollClipDisabled()
    .accessibilityLabel("Channels you follow")
    .accessibilityIdentifier("live.twitch.channels")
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
      VStack(alignment: .leading, spacing: 12) {
        Text("Past broadcasts from channels you follow").livePageSectionTitle()
        ScrollView(.horizontal, showsIndicators: false) {
          LazyHStack(alignment: .top, spacing: 14) {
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
    VStack(alignment: .leading, spacing: 6) {
      LiveTwitchThumbnail(url: video.previewURL) { EmptyView() } trailing: {
        LiveTwitchBadge(
          text: Text(verbatim: LiveTwitchFormat.clock(TimeInterval(video.lengthSeconds))), tint: .black.opacity(0.75)
        )
      }
      Text(verbatim: video.title).font(.footnote.weight(.semibold)).lineLimit(2)
      Text(verbatim: video.owner.name).font(.caption).foregroundStyle(.secondary)
    }
    .frame(width: 240, alignment: .leading)
  }
}
