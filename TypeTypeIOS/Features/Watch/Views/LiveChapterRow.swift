import SwiftUI

struct LiveChapterRow: View {
  let chapter: LivePlaybackChapter
  let isCurrent: Bool
  let action: () -> Void
  @Environment(\.themePalette) private var palette

  var body: some View {
    Button(action: action) {
      HStack(spacing: 12) {
        if let preview = chapter.previewURL.flatMap(URL.init(string:)) {
          LiveRemoteImage(url: preview)
            .frame(width: 96, height: 54)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .accessibilityHidden(true)
        }
        VStack(alignment: .leading, spacing: 2) {
          Text(LivePlaybackChapterNavigator.timeText(for: chapter))
            .font(.caption2.monospacedDigit())
            .foregroundStyle(.secondary)
          Text(chapter.title)
            .font(.subheadline.weight(isCurrent ? .semibold : .regular))
            .foregroundStyle(isCurrent ? palette.accent : .primary)
            .lineLimit(2)
            .multilineTextAlignment(.leading)
        }
        Spacer(minLength: 0)
      }
      .frame(minHeight: 44)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel("Chapter \(LivePlaybackChapterNavigator.timeText(for: chapter)), \(chapter.title)")
    .accessibilityHint("Seeks to this chapter")
    .accessibilityAddTraits(isCurrent ? .isSelected : [])
  }
}
