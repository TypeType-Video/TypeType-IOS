import SwiftUI

struct LiveTwitchFollowedSections: View {
  @ObservedObject var model: LiveTwitchFollowedModel
  @Environment(\.liveTwitchAccount) private var account
  @Environment(\.liveTwitchPlay) private var play

  var body: some View {
    VStack(alignment: .leading, spacing: 28) {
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
        if !model.live.isEmpty {
          section("Live from channels you follow") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 16, alignment: .top)], spacing: 22) {
              ForEach(model.live) { stream in
                Button { play(LiveTwitchPlayback.item(live: stream)) } label: { LiveTwitchStreamCard(stream: stream) }
                  .buttonStyle(.plain)
              }
            }
          }
        }
        if !model.videos.isEmpty {
          section("Past broadcasts from channels you follow") {
            ScrollView(.horizontal, showsIndicators: false) {
              LazyHStack(alignment: .top, spacing: 14) {
                ForEach(model.videos) { video in
                  Button { play(LiveTwitchPlayback.item(video: video)) } label: {
                    VStack(alignment: .leading, spacing: 6) {
                      LiveTwitchThumbnail(url: video.previewURL) { EmptyView() } trailing: {
                        LiveTwitchBadge(text: Text(verbatim: LiveTwitchFormat.clock(TimeInterval(video.lengthSeconds))), tint: .black.opacity(0.75))
                      }
                      Text(verbatim: video.title).font(.footnote.weight(.semibold)).lineLimit(2)
                      Text(verbatim: video.owner.name).font(.caption).foregroundStyle(.secondary)
                    }
                    .frame(width: 240, alignment: .leading)
                  }
                  .buttonStyle(.plain)
                  .accessibilityLabel(Text(verbatim: "\(video.owner.name): \(video.title)"))
                }
              }
            }
          }
        }
        if !model.channels.isEmpty {
          section("Channels you follow") {
            ScrollView(.horizontal, showsIndicators: false) {
              LazyHStack(spacing: 16) {
                ForEach(channelsLiveFirst, id: \.login) { user in
                  let isLive = liveLogins.contains(user.login)
                  NavigationLink(value: LiveTwitchRoute.channel(user.login)) {
                    VStack(spacing: 6) {
                      LiveChannelRingAvatar(url: user.avatarURL, isLive: isLive)
                      Text(verbatim: user.displayName)
                        .font(.caption)
                        .foregroundStyle(isLive ? Color.primary : Color.secondary)
                        .lineLimit(1)
                        .frame(width: 76)
                    }
                  }
                  .buttonStyle(.plain)
                  .accessibilityLabel(Text(verbatim: user.displayName))
                  .accessibilityValue(isLive ? Text("Live") : Text(verbatim: ""))
                }
              }
            }
          }
        }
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

  private var liveLogins: Set<String> {
    Set(model.live.map(\.user.login))
  }

  // Live channels first, the rest keep the server order.
  private var channelsLiveFirst: [LiveTwitchUser] {
    let live = liveLogins
    return model.channels.filter { live.contains($0.login) } + model.channels.filter { !live.contains($0.login) }
  }

  private func section<Content: View>(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) -> some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(title).liveSectionHeader()
      content()
    }
  }
}

private struct LiveChannelRingAvatar: View {
  let url: String
  let isLive: Bool
  @Environment(\.themePalette) private var palette

  var body: some View {
    LiveTwitchAvatar(url: url, size: 60)
      .padding(3)
      .overlay {
        Circle().strokeBorder(isLive ? Color.red : Color.secondary.opacity(0.25), lineWidth: isLive ? 2.5 : 1)
      }
      .overlay(alignment: .bottom) {
        if isLive {
          Text("LIVE")
            .font(.system(size: 9, weight: .heavy))
            .foregroundStyle(.white)
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .background(Color.red, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
            .overlay {
              RoundedRectangle(cornerRadius: 4, style: .continuous).strokeBorder(palette.background, lineWidth: 1.5)
            }
            .offset(y: 6)
            .accessibilityHidden(true)
        }
      }
      .padding(.bottom, 4)
  }
}
