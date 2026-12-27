import SwiftUI

struct LiveTwitchUnfinished: View {
  let items: [LiveHistoryItem]
  @Environment(\.liveTwitchPlay) private var play

  var body: some View {
    if !items.isEmpty {
      VStack(alignment: .leading, spacing: LiveSpace.small) {
        Text("To finish").livePageSectionTitle()
        ScrollView(.horizontal, showsIndicators: false) {
          LazyHStack(alignment: .top, spacing: LiveSpace.small) {
            ForEach(items) { item in
              Button { play(item.video) } label: { card(item) }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel(Text(verbatim: "\(item.channelName): \(item.title)"))
                .accessibilityValue(Text(verbatim: item.timeLeft()))
                .accessibilityIdentifier("live.twitch.unfinished.card")
            }
          }
        }
        .scrollClipDisabled()
      }
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier("live.twitch.unfinished")
    }
  }

  private func card(_ item: LiveHistoryItem) -> some View {
    VStack(alignment: .leading, spacing: LiveSpace.tight) {
      LiveTwitchThumbnail(url: item.thumbnail, progress: item.progressFraction) { EmptyView() } trailing: {
        LiveThumbnailBadge(text: Text(verbatim: item.shortTimeLeft()))
      }
      .livePlayerAnchor(item.url)
      Text(verbatim: item.title).liveText(.strong).lineLimit(2).multilineTextAlignment(.leading)
      Text(verbatim: item.channelName).liveText(.detail).foregroundStyle(.secondary).lineLimit(1)
    }
    .frame(width: LiveVideoCardMetrics.smallCard, alignment: .leading)
  }
}
