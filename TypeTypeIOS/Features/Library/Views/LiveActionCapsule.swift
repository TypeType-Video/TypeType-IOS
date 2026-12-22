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
    .foregroundStyle(isActive ? palette.activeActionForeground : .primary)
    .padding(.horizontal, 16)
    .frame(minHeight: 44)
    .background { LiveActionCapsuleBackground(isActive: isActive) }
    .contentShape(Capsule())
  }
}

// Flat chips as on the web and TV clients: one grey fill, no glass, stroke or shadow; the accent marks the active one.
struct LiveActionCapsuleBackground: View {
  var isActive = false
  @Environment(\.themePalette) private var palette

  var body: some View {
    Capsule(style: .continuous)
      .fill(isActive ? palette.accent : palette.groupedSurface)
  }
}

extension ThemePalette {
  var activeActionFill: Color { accent }
  var activeActionForeground: Color { onAccent }
}
