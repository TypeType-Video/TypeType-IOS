import SwiftUI

struct LiveRecentChannelsRow: View {
  let channels: [LiveRecentChannel]
  let onAll: () -> Void
  let onOpen: (LiveRecentChannel) -> Void
  @Environment(\.themePalette) private var palette
  @ScaledMetric(relativeTo: .footnote) private var width = 72.0

  var body: some View {
    ScrollView(.horizontal, showsIndicators: false) {
      LazyHStack(alignment: .top, spacing: LiveSpace.tight) {
        ForEach(channels) { channel in
          Button { onOpen(channel) } label: {
            LiveChannelRingLabel(name: channel.name, url: channel.avatar, ring: channel.ring)
          }
          .buttonStyle(.plain)
          .accessibilityHint("Opens the channel")
        }
        Button(action: onAll) {
          VStack(spacing: LiveSpace.tight) {
            Image(systemName: "person.2")
              .liveText(.title)
              .frame(width: 60, height: 60)
              .background(palette.groupedSurface, in: Circle())
              .padding(LiveSpace.hair)
              .padding(.bottom, LiveSpace.hair)
            Text("All").liveText(.detail).frame(width: width)
          }
          .foregroundStyle(.primary)
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("All channels")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.default, onAll)
        .accessibilityIdentifier("live.subscriptions.all-channels")
      }
    }
    .scrollClipDisabled()
    .accessibilityIdentifier("live.subscriptions.recent-channels")
  }
}
