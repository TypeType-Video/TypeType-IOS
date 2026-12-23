import SwiftUI

struct LiveTwitchChannelHeader: View {
  let channel: LiveTwitchChannel
  let follow: LiveTwitchFollowModel
  let alerts: LiveTwitchLiveAlertsModel
  @State private var showsWholeDescription = false

  var body: some View {
    VStack(alignment: .leading, spacing: LiveSpace.small) {
      // The picture of the live already fills the top of the page.
      if let banner {
        LiveChannelBanner(url: banner)
          .padding(.horizontal, -LiveSpace.regular)
          .padding(.bottom, -LiveSpace.section)
      }
      HStack(spacing: LiveSpace.small) {
        LiveTwitchAvatar(url: channel.user.avatarURL, size: 72)
          .overlay { Circle().strokeBorder(.white.opacity(0.12), lineWidth: 1) }
        VStack(alignment: .leading, spacing: 2) {
          Text(verbatim: channel.user.name)
            .liveText(.section)
            .accessibilityAddTraits(.isHeader)
          audience
            .liveText(.text)
            .foregroundStyle(.secondary)
        }
      }
      LiveTwitchFollowRow(login: channel.user.login, model: follow, alerts: alerts)
      if !channel.description.isEmpty {
        Button { withAnimation(LiveMotion.natural.current) { showsWholeDescription.toggle() } } label: {
          Text(verbatim: channel.description)
            .liveText(.text)
            .foregroundStyle(.secondary)
            .lineLimit(showsWholeDescription ? nil : 2)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(alignment: .top) {
      if channel.live == nil { LiveChannelLight(url: banner ?? LiveImageURLResolver.resolve(channel.user.avatarURL)) }
    }
  }

  private var banner: URL? {
    guard channel.live == nil else { return nil }
    return channel.bannerURL.flatMap { $0.isEmpty ? nil : LiveImageURLResolver.resolve($0) }
  }

  private var audience: Text {
    let followers = Text("\(LiveTwitchFormat.count(channel.followers)) followers")
    return channel.live == nil ? followers + Text(verbatim: " · ") + Text("Offline") : followers
  }
}

struct LiveTwitchChannelLive: View {
  let stream: LiveTwitchStream
  @Environment(\.liveTwitchPlay) private var play

  var body: some View {
    Button { play(LiveTwitchPlayback.item(live: stream)) } label: { LiveTwitchPoster(stream: stream, namesChannel: false) }
      .buttonStyle(LivePressStyle(scale: 0.98))
      .background(alignment: .top) { LiveChannelLight(url: LiveImageURLResolver.resolve(stream.previewURL)) }
  }
}

struct LiveTwitchChannelTags: View {
  let tags: [String]

  var body: some View {
    ScrollView(.horizontal, showsIndicators: false) {
      HStack(spacing: LiveSpace.tight) {
        ForEach(tags, id: \.self) { tag in
          NavigationLink(value: LiveTwitchRoute.tag(tag)) {
            Text(verbatim: tag)
              .liveText(.detail)
              .padding(.horizontal, LiveSpace.small)
              .frame(minHeight: 32)
              .background(.primary.opacity(0.08), in: Capsule())
              .frame(minHeight: LiveTarget.minimum)
              .contentShape(Rectangle())
          }
          .buttonStyle(.plain)
          .accessibilityLabel(Text("See the lives tagged \(tag)"))
        }
      }
    }
    .scrollClipDisabled()
  }
}
