import SwiftUI

// A soft glow of the video's own colours behind the player and the top of the page, like the light a screen throws
// on the wall. Built from the poster: a live frame would cost a read-back of every picture.
struct LiveWatchAmbientLight: View {
  let posterURL: URL?
  let aspectRatio: CGFloat
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.imagePipeline) private var pipeline
  @State private var glow: UIImage?

  var body: some View {
    GeometryReader { proxy in
      if let glow {
        Image(uiImage: glow)
          .resizable()
          .frame(width: proxy.size.width, height: proxy.size.width * 1.7 / aspectRatio)
          .opacity(colorScheme == .dark ? 0.5 : 0.4)
          .transition(.opacity)
      }
    }
    .ignoresSafeArea(edges: .top)
    .allowsHitTesting(false)
    .accessibilityHidden(true)
    .task(id: posterURL) { await light() }
  }

  private func light() async {
    var next: UIImage?
    if let url = LiveImageURLResolver.resolve(posterURL), let poster = await pipeline.image(for: url, maxPixelSize: 160) {
      next = await LiveAmbientGlow.render(poster)
    }
    guard !Task.isCancelled else { return }
    withAnimation(.easeOut(duration: 0.3)) { glow = next }
  }
}
