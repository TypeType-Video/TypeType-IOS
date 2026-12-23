import SwiftUI

extension View {
  // Pinned without a lazy stack: lazy rows of different heights make the page jump on the way back up.
  func liveSticksToTop(gutter: CGFloat = 0) -> some View {
    modifier(LiveStickyHeader(gutter: gutter))
  }
}

private struct LiveStickyHeader: ViewModifier {
  let gutter: CGFloat
  @Environment(\.themePalette) private var palette

  func body(content: Content) -> some View {
    content
      .background(alignment: .top) {
        VStack(spacing: 0) {
          palette.background
          LinearGradient(colors: [palette.background, palette.background.opacity(0)], startPoint: .top, endPoint: .bottom)
            .frame(height: LiveSpace.small)
        }
        .padding(.horizontal, -gutter)
        .padding(.bottom, -LiveSpace.small)
        .visualEffect { view, proxy in
          view.opacity(Double(((8 - proxy.frame(in: .scrollView(axis: .vertical)).minY) / 8).unit))
        }
      }
      .visualEffect { view, proxy in
        view.offset(y: max(0, -proxy.frame(in: .scrollView(axis: .vertical)).minY))
      }
  }
}
