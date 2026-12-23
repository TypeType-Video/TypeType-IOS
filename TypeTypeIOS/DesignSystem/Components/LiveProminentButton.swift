import SwiftUI

private struct LiveProminentButton: ViewModifier {
  @Environment(\.themePalette) private var palette
  @Environment(\.isEnabled) private var isEnabled

  func body(content: Content) -> some View {
    content
      .buttonStyle(.borderedProminent)
      .tint(palette.accent)
      .buttonBorderShape(.capsule)
      .controlSize(.large)
      .liveText(.strong)
      .foregroundStyle(isEnabled ? palette.onAccent : Color.secondary)
  }
}

extension View {
  func liveProminentButton() -> some View {
    modifier(LiveProminentButton())
  }
}
