import SwiftUI

// A soft glow of the video's own colours behind the player and the top of the page, like the light a screen throws
// on the wall. Built from the poster: it is already loaded for the page, and a live frame would cost a read-back of
// every picture.
struct LiveWatchAmbientLight: View {
  let posterURL: URL?
  let aspectRatio: CGFloat
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    LiveRemoteImage(url: posterURL, contentMode: .fill)
      .aspectRatio(aspectRatio / 1.7, contentMode: .fit)
      .frame(maxWidth: .infinity)
      .clipped()
      .blur(radius: 60, opaque: false)
      .saturation(1.3)
      .opacity(colorScheme == .dark ? 0.5 : 0.4)
      .mask {
        LinearGradient(
          stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.45), .init(color: .clear, location: 1)],
          startPoint: .top,
          endPoint: .bottom
        )
      }
      .ignoresSafeArea(edges: .top)
      .allowsHitTesting(false)
      .accessibilityHidden(true)
  }
}
