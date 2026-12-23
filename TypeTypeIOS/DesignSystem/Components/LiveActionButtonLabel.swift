import SwiftUI

struct LiveActionButtonLabel: View {
  let icon: String
  let title: LocalizedStringKey?
  var isActive = false
  @Environment(\.themePalette) private var palette

  var body: some View {
    HStack(spacing: LiveSpace.tight) {
      Image(systemName: icon).font(.body.weight(.medium))
      if let title { Text(title).liveText(.strong).lineLimit(1) }
    }
    .foregroundStyle(isActive ? palette.accent : .primary)
    .padding(.horizontal, title == nil ? 0 : LiveSpace.regular)
    .frame(minWidth: LiveTarget.minimum, minHeight: LiveTarget.minimum)
    .background(palette.groupedSurface, in: Capsule())
    .contentShape(Capsule())
  }
}
