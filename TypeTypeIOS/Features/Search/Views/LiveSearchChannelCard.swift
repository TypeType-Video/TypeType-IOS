import SwiftUI

struct LiveSearchChannelCard: View {
  let channel: LiveChannelResult
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      HStack(spacing: LiveSpace.small) {
        LiveRemoteImage(url: channel.thumbnail)
          .frame(width: 60, height: 60)
          .clipShape(Circle())
        VStack(alignment: .leading, spacing: 2) {
          HStack(spacing: LiveSpace.hair) {
            Text(channel.name).liveText(.title).lineLimit(1)
            if channel.isVerified {
              Image(systemName: "checkmark.seal.fill")
                .liveText(.detail)
                .foregroundStyle(.secondary)
                .accessibilityLabel("Verified")
            }
          }
          Text(LiveVideoMetadataFormatter.subscribers(channel.subscriberCount))
            .liveText(.detail)
            .foregroundStyle(.secondary)
          if !channel.description.isEmpty {
            Text(channel.description).liveText(.detail).foregroundStyle(.secondary).lineLimit(1)
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        Image(systemName: "chevron.right").liveText(.detail).fontWeight(.semibold).foregroundStyle(.tertiary)
      }
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityIdentifier("live.search.channel")
  }
}
