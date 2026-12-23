import SwiftUI

struct LiveChannelBanner: View {
  @Environment(\.horizontalSizeClass) private var sizeClass
  @Environment(\.themePalette) private var palette
  let url: URL?

  var body: some View {
    GeometryReader { proxy in
      // At rest the banner starts below the bar: the gap above it is filled by stretching, so the picture runs
      // behind the bar and keeps growing when the page is pulled down.
      let stretch = max(proxy.frame(in: .global).minY, 0)
      LiveRemoteImage(url: url)
        .frame(width: proxy.size.width, height: proxy.size.height + stretch)
        .overlay {
          LinearGradient(
            stops: [
              .init(color: .black.opacity(0.45), location: 0),
              .init(color: .clear, location: 0.35),
              .init(color: .clear, location: 0.6),
              .init(color: palette.background, location: 1),
            ],
            startPoint: .top,
            endPoint: .bottom
          )
        }
        .offset(y: -stretch)
    }
    .aspectRatio(sizeClass == .regular ? 5 : 16 / 6, contentMode: .fit)
    .accessibilityHidden(true)
  }
}

// The colour of the channel goes on under its name and fades into the page.
struct LiveChannelLight: View {
  let url: URL?

  var body: some View {
    LiveRemoteImage(url: url)
      .frame(height: 360)
      .blur(radius: 60, opaque: true)
      .opacity(0.4)
      .mask { LinearGradient(colors: [.black, .black.opacity(0)], startPoint: .top, endPoint: .bottom) }
      .padding(.horizontal, -LiveSpace.wide)
      .padding(.top, -120)
      .allowsHitTesting(false)
      .accessibilityHidden(true)
  }
}
