import SwiftUI

// Buttons nobody sees: they only give a page its keys, listed when the command key is held.
struct LiveKeyboardShortcuts<Keys: View>: View {
  @ViewBuilder let keys: Keys

  var body: some View {
    Group { keys }
      .opacity(0)
      .allowsHitTesting(false)
      .accessibilityHidden(true)
  }
}
