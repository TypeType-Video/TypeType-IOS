import SwiftUI

struct LiveAdminAllowedChannelRow: View {
  let item: LiveContentControlItem

  var body: some View {
    VStack(alignment: .leading, spacing: 3) {
      Text(item.name ?? String(localized: "Channel"))
        .liveText(.title)
      Text(item.url)
        .liveText(.detail)
        .foregroundStyle(.secondary)
        .lineLimit(2)
    }
  }
}

struct LiveAdminAllowedPlaylistRow: View {
  let item: LiveAllowedPlaylistItem

  var body: some View {
    VStack(alignment: .leading, spacing: 3) {
      Text(item.title ?? String(localized: "Playlist"))
        .liveText(.title)
      if let uploader = item.uploaderName {
        Text(uploader)
          .liveText(.detail)
          .foregroundStyle(.secondary)
      }
      Text(item.url)
        .liveText(.detail)
        .foregroundStyle(.tertiary)
        .lineLimit(2)
    }
  }
}
