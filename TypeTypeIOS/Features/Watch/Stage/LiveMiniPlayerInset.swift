import SwiftUI

private struct LiveMiniPlayerInsetKey: EnvironmentKey {
  static let defaultValue: CGFloat = 0
}

extension EnvironmentValues {
  var liveMiniPlayerInset: CGFloat {
    get { self[LiveMiniPlayerInsetKey.self] }
    set { self[LiveMiniPlayerInsetKey.self] = newValue }
  }
}

extension View {
  // The last rows of a tab can scroll above the bar of the player. In the corner of an iPad it covers nothing.
  func liveClearsMiniPlayer() -> some View {
    modifier(LiveMiniPlayerClearance())
  }
}

private struct LiveMiniPlayerClearance: ViewModifier {
  @Environment(\.liveMiniPlayerInset) private var inset
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass

  func body(content: Content) -> some View {
    content.safeAreaPadding(.bottom, horizontalSizeClass == .regular ? 0 : inset)
  }
}
