import SwiftUI

struct LiveTwitchLiveNow: View {
  let spotlight: LiveTwitchSpotlight
  @Environment(\.liveTwitchPlay) private var play

  var body: some View {
    if spotlight.stream != nil || spotlight.isWaiting {
      VStack(alignment: .leading, spacing: 12) {
        Text("Live now").livePageSectionTitle()
        if let stream = spotlight.stream {
          Button { play(LiveTwitchPlayback.item(live: stream)) } label: { LiveTwitchSpotlightCard(stream: stream) }
            .buttonStyle(.plain)
        } else {
          LiveTwitchSpotlightShape { TypeTypeSkeleton(cornerRadius: 20) }
        }
        if !spotlight.others.isEmpty {
          ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(alignment: .top, spacing: 14) {
              ForEach(spotlight.others) { stream in
                Button { play(LiveTwitchPlayback.item(live: stream)) } label: {
                  LiveTwitchStreamCard(stream: stream).frame(width: 260)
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
}

// A picture as wide as an iPad would push everything else off the screen.
private struct LiveTwitchSpotlightShape<Content: View>: View {
  @Environment(\.horizontalSizeClass) private var sizeClass
  @ViewBuilder let content: Content

  var body: some View {
    Color.clear
      .aspectRatio(sizeClass == .regular ? 5 / 2 : 3 / 2, contentMode: .fit)
      .overlay { content }
      .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
  }
}

private struct LiveTwitchSpotlightCard: View {
  let stream: LiveTwitchStream

  var body: some View {
    LiveTwitchSpotlightShape {
      LiveRemoteImage(url: LiveImageURLResolver.resolve(stream.previewURL), contentMode: .fill)
        .overlay {
          LinearGradient(
            stops: [.init(color: .clear, location: 0.35), .init(color: .black.opacity(0.85), location: 1)],
            startPoint: .top, endPoint: .bottom
          )
        }
    }
    .overlay(alignment: .topLeading) {
      LiveTwitchBadge(text: Text("LIVE") + Text(verbatim: " · \(LiveTwitchFormat.count(stream.viewers))"), tint: .red)
        .padding(12)
    }
    .overlay(alignment: .bottomLeading) { caption.padding(16) }
    .contentShape(Rectangle())
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text("\(stream.user.name) live: \(stream.title)"))
    .accessibilityValue(Text("\(LiveTwitchFormat.count(stream.viewers)) watching"))
    .accessibilityHint(Text("Plays the live."))
    .accessibilityIdentifier("live.twitch.spotlight")
  }

  private var caption: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(verbatim: stream.title)
        .font(.title3.weight(.heavy))
        .fontDesign(.rounded)
        .lineLimit(2)
        .multilineTextAlignment(.leading)
      HStack(spacing: 8) {
        LiveTwitchAvatar(url: stream.user.avatarURL, size: 24)
        Text(verbatim: [stream.user.name, stream.game?.name].compactMap { $0 }.joined(separator: " · "))
          .font(.subheadline)
          .lineLimit(1)
      }
    }
    .foregroundStyle(.white)
    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
  }
}
