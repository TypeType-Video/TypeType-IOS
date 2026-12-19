import SwiftUI

struct LiveActionCapsule: View {
  let systemImage: String
  let title: LocalizedStringKey
  var isActive = false
  @Environment(\.themePalette) private var palette

  var body: some View {
    HStack(spacing: 6) {
      Image(systemName: systemImage)
        .font(.body.weight(.medium))
      Text(title)
        .font(.subheadline.weight(.semibold))
        .lineLimit(1)
    }
    .foregroundStyle(foreground)
    .padding(.horizontal, 14)
    .padding(.vertical, 8)
    .frame(minHeight: 40)
    .background { background }
    .padding(.vertical, 2)
    .contentShape(Rectangle())
  }

  // Filled with the accent on glass; the older fill only washes the page with it.
  private var foreground: Color {
    guard isActive else { return .primary }
    if #available(iOS 26.0, *) { return palette.onAccent }
    return palette.accent
  }

  @ViewBuilder
  private var background: some View {
    if #available(iOS 26.0, *) {
      Capsule()
        .fill(isActive ? palette.accent : palette.rowBackground.opacity(0.55))
        .brightness(isActive ? 0 : 0.12)
        .glassEffect(.regular.tint(isActive ? palette.accent : palette.rowBackground), in: .capsule)
    } else {
      Capsule()
        .fill(isActive ? palette.accent.opacity(0.16) : palette.elevatedSurface)
        .overlay(
          Capsule().strokeBorder(
            isActive ? palette.accent.opacity(0.35) : Color.primary.opacity(0.14),
            lineWidth: 1
          )
        )
    }
  }
}
