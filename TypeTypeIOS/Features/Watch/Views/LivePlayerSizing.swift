import SwiftUI

struct LivePlayerSizing: ViewModifier {
  let isFullscreen: Bool
  let cinemaMode: Bool
  var isScrolled = false
  // The page frame follows the picture, so a 2:1 or 4:3 video gets no black bars inside a fixed 16:9 box.
  var aspectRatio: CGFloat = 16 / 9

  @ViewBuilder
  func body(content: Content) -> some View {
    if isFullscreen {
      content
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
        // Outermost: a layout priority buried in another modifier never reaches the parent VStack.
        .layoutPriority(1)
    } else {
      content
        .aspectRatio(aspectRatio, contentMode: .fit)
        .clipShape(
          UnevenRoundedRectangle(
            topLeadingRadius: cinemaMode ? 0 : 16,
            bottomLeadingRadius: lowerRadius,
            bottomTrailingRadius: lowerRadius,
            topTrailingRadius: cinemaMode ? 0 : 16,
            style: .continuous
          )
        )
    }
  }

  private var lowerRadius: CGFloat {
    guard isScrolled else { return cinemaMode ? 0 : 16 }
    return 24
  }
}
