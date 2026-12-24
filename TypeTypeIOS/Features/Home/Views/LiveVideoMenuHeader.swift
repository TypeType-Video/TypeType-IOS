import SwiftUI

struct LiveVideoMenuHeader: View {
  let video: LiveVideoItem
  let branding: LiveVideoBranding

  var body: some View {
    HStack(spacing: LiveSpace.small) {
      LiveRemoteImage(url: branding.thumbnailURL)
        .frame(width: 96, height: 54)
        .clipShape(RoundedRectangle(cornerRadius: LiveSpace.tight, style: .continuous))
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 2) {
        Text(branding.title)
          .liveText(.strong)
          .lineLimit(2)
        if !video.uploaderName.isEmpty {
          Text(video.uploaderName)
            .liveText(.detail)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
      }
      Spacer(minLength: 0)
    }
    .padding(.horizontal, LiveSpace.regular)
    .padding(.bottom, LiveSpace.small)
    .accessibilityElement(children: .combine)
  }
}

// The four actions people reach for, on one line under the thumb.
struct LiveVideoMenuTiles: View {
  let video: LiveVideoItem
  let isInWatchLater: Bool
  let onWatchLater: () -> Void
  let onPlaylist: () -> Void
  let onDownload: () -> Void
  let shareURL: URL?
  let originalURL: URL?
  let onShare: (URL) -> Void
  @Environment(\.dismiss) private var dismiss
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  var body: some View {
    let large = dynamicTypeSize.isAccessibilitySize
    let layout = large ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: LiveSpace.tight))
    layout {
      if video.belongsToLibrary {
        tile(isInWatchLater ? "Saved" : "Later", isInWatchLater ? "clock.badge.checkmark" : "clock", action: onWatchLater)
          .accessibilityLabel(isInWatchLater ? "Remove from Watch later" : "Add to Watch later")
        tile("Playlist", "rectangle.stack.badge.plus", action: onPlaylist)
          .accessibilityLabel("Save to playlist")
      }
      if video.isDownloadable { tile("Download", "arrow.down.circle", action: onDownload) }
      if shareURL != nil {
        Menu {
          LiveShareLinks(typeTypeURL: shareURL, originalURL: originalURL) { url in
            onShare(url)
            dismiss()
          }
        } label: {
          Label("Share", systemImage: "square.and.arrow.up")
        }
        .menuStyle(.button)
        .buttonStyle(LiveMenuTileStyle(isRow: large))
      }
    }
    .buttonStyle(LiveMenuItemStyle(look: LiveMenuTileStyle(isRow: large)))
    .padding(.horizontal, large ? 0 : LiveSpace.regular)
    .padding(.bottom, LiveSpace.tight)
  }

  private func tile(_ title: LocalizedStringKey, _ icon: String, action: @escaping () -> Void) -> some View {
    Button(action: action) { Label(title, systemImage: icon) }
  }
}

private struct LiveMenuTileStyle: ButtonStyle {
  let isRow: Bool
  @Environment(\.themePalette) private var palette

  func makeBody(configuration: Configuration) -> some View {
    if isRow {
      LiveDotMenuRowStyle().makeBody(configuration: configuration)
    } else {
      configuration.label
        .labelStyle(LiveTileLabelStyle())
        .frame(maxWidth: .infinity, minHeight: 64)
        .background(palette.groupedSurface, in: RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous))
        .opacity(configuration.isPressed ? 0.6 : 1)
        .contentShape(Rectangle())
    }
  }
}

private struct LiveTileLabelStyle: LabelStyle {
  func makeBody(configuration: Configuration) -> some View {
    VStack(spacing: LiveSpace.tight) {
      configuration.icon.font(.title3)
      configuration.title
        .liveText(.detail).fontWeight(.semibold)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }
  }
}
