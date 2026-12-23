import SwiftUI

// A pile of videos: the sheets behind the picture tell it from a single one.
struct LivePlaylistCard: View {
  let title: String
  var detail = ""
  let cover: URL?
  let count: Int
  let identifier: String
  let onOpen: () -> Void
  var removeTitle: LocalizedStringKey = "Delete"
  var onRemove: (() -> Void)?
  @Environment(\.themePalette) private var palette

  var body: some View {
    Button(action: onOpen) {
      VStack(alignment: .leading, spacing: LiveSpace.tight) {
        VStack(spacing: 2) {
          sheet(inset: 20)
          sheet(inset: 10)
          LivePlaylistCover(url: cover)
            .overlay(alignment: .bottomTrailing) {
              LiveThumbnailBadge(text: Text(count, format: .number)).padding(LiveSpace.tight)
            }
        }
        VStack(alignment: .leading, spacing: 2) {
          Text(verbatim: title).liveText(.strong).foregroundStyle(.primary).lineLimit(2)
          if !detail.isEmpty {
            Text(verbatim: detail).liveText(.detail).foregroundStyle(.secondary).lineLimit(1)
          }
        }
        .multilineTextAlignment(.leading)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .contextMenu {
      Button("Open", systemImage: "rectangle.stack", action: onOpen)
      if let onRemove {
        Button(removeTitle, systemImage: "trash", role: .destructive, action: onRemove)
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("\(title), \(count) videos")
    .accessibilityAddTraits(.isButton)
    .accessibilityAction(.default, onOpen)
    .accessibilityIdentifier(identifier)
  }

  private func sheet(inset: CGFloat) -> some View {
    UnevenRoundedRectangle(topLeadingRadius: LiveSpace.hair, topTrailingRadius: LiveSpace.hair, style: .continuous)
      .fill(palette.elevatedSurface)
      .frame(height: 3)
      .padding(.horizontal, inset)
  }
}

struct LivePlaylistCover: View {
  let url: URL?
  var cornerRadius = LiveRadius.thumbnail
  @Environment(\.themePalette) private var palette

  var body: some View {
    Color.clear
      .aspectRatio(16 / 9, contentMode: .fit)
      .overlay {
        if let url {
          LiveRemoteImage(url: url)
        } else {
          ZStack {
            palette.surface
            Image(systemName: "rectangle.stack").font(.title2).foregroundStyle(.secondary)
          }
        }
      }
      .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
  }
}
