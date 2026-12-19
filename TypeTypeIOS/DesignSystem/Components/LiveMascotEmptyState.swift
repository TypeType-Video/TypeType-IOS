import SwiftUI

// The pixel mascots already ship in the asset catalog (used by the demo scenes); empty pages reuse them so an empty
// list reads as "nothing here yet" instead of a blank screen with a system glyph.
enum LiveMascot: String {
  case cat = "DemoPixelCat"
  case dog = "DemoPixelDog"
  case television = "DemoPixelTV"
  case bird = "DemoPixelBird"
}

struct LiveMascotEmptyState: View {
  let mascot: LiveMascot
  let title: Text
  let description: Text

  var body: some View {
    ContentUnavailableView {
      VStack(spacing: 16) {
        Image(mascot.rawValue)
          .resizable()
          .interpolation(.none)
          .scaledToFit()
          .frame(maxWidth: 150, maxHeight: 130)
          .accessibilityHidden(true)
        title
          .fontDesign(.rounded)
      }
    } description: {
      description
    }
    .liveThemedEmptyState()
  }
}
