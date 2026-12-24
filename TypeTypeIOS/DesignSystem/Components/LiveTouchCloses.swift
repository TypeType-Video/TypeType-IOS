import SwiftUI

extension View {
  // A sheet that leaves the page behind it in use does not close by itself when that page is touched.
  func liveTouchCloses(_ isShown: Bool, close: @escaping () -> Void) -> some View {
    overlay {
      if isShown {
        Color.clear
          .contentShape(Rectangle())
          .onTapGesture(perform: close)
          .accessibilityHidden(true)
      }
    }
  }
}
