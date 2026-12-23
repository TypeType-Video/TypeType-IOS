import SwiftUI

// The live of a followed channel, as the poster at the door of a theatre.
struct LiveTwitchPoster: View {
  let stream: LiveTwitchStream
  // On the page of the channel its name is already there.
  var namesChannel = true
  @Environment(\.horizontalSizeClass) private var sizeClass

  var body: some View {
    // A picture as wide as an iPad would push everything else off the screen.
    Color.clear
      .aspectRatio(sizeClass == .regular ? 5 / 2 : namesChannel ? 1 : 16 / 10, contentMode: .fit)
      .overlay { LiveRemoteImage(url: LiveImageURLResolver.resolve(stream.previewURL), contentMode: .fill) }
      .overlay(alignment: .bottom) { caption }
      .overlay(alignment: .topLeading) { LiveTwitchOnAir(stream: stream).padding(LiveSpace.small) }
      .clipShape(RoundedRectangle(cornerRadius: LiveRadius.card, style: .continuous))
      .livePlayerAnchor(LiveTwitchPlayback.item(live: stream).url)
      .contentShape(Rectangle())
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(Text("\(stream.user.name) live: \(stream.title)"))
      .accessibilityValue(Text("\(LiveTwitchFormat.count(stream.viewers)) watching"))
      .accessibilityHint(Text("Plays the live."))
      .accessibilityIdentifier("live.twitch.spotlight")
  }

  private var caption: some View {
    VStack(alignment: .leading, spacing: LiveSpace.tight) {
      Text(verbatim: stream.title)
        .liveText(.section)
        .lineLimit(2)
        .multilineTextAlignment(.leading)
      HStack(spacing: LiveSpace.tight) {
        if namesChannel { LiveTwitchAvatar(url: stream.user.avatarURL, size: 28) }
        Text(verbatim: [namesChannel ? stream.user.name : nil, stream.game?.name].compactMap { $0 }.joined(separator: " · "))
          .liveText(.strong)
          .lineLimit(1)
      }
    }
    .foregroundStyle(.white)
    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(LiveSpace.regular)
    .padding(.top, LiveSpace.section)
    .background { LiveCaptionShade() }
  }
}
