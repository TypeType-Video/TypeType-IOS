import SwiftUI

struct LivePlaybackQueueRow: View {
  @Environment(\.themePalette) private var palette
  let video: LiveVideoItem
  let isCurrent: Bool
  let deArrowStore: LiveDeArrowStore
  let onPlay: () -> Void
  let onPlayNext: () -> Void
  let onRemove: () -> Void

  var body: some View {
    HStack(spacing: 0) {
      LiveVideoCard(
        video: video, format: .row, note: "", isCurrent: isCurrent, deArrowStore: deArrowStore,
        action: { if !isCurrent { onPlay() } }
      )
      if !isCurrent {
        LiveDotMenu(risesFromBottom: false) {
          Button("Play next", systemImage: "text.insert", action: onPlayNext)
          Button("Remove", systemImage: "trash", role: .destructive, action: onRemove)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Queue options")
      }
    }
    .listRowBackground(isCurrent ? palette.accent.opacity(0.1) : Color.clear)
  }
}
