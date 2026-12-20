import SwiftUI

struct LiveRecentChannelsRow: View {
  let channels: [LiveRecentChannel]
  let onOpen: (LiveRecentChannel) -> Void

  var body: some View {
    ScrollView(.horizontal, showsIndicators: false) {
      LazyHStack(spacing: 12) {
        ForEach(channels) { channel in
          Button { onOpen(channel) } label: {
            LiveChannelRingLabel(name: channel.name, url: channel.avatar, ring: channel.ring)
          }
          .buttonStyle(.plain)
          .accessibilityHint("Opens the channel")
        }
      }
    }
    .scrollClipDisabled()
    .accessibilityIdentifier("live.subscriptions.recent-channels")
  }
}
