import SwiftUI
import UIKit

struct LiveSeekbarThumb: View {
  let icon: LiveSeekbarIcon
  let isScrubbing: Bool
  var tint: Color = .white

  static func size(for icon: LiveSeekbarIcon, isScrubbing: Bool) -> CGFloat {
    switch icon {
    case .plain: isScrubbing ? 20 : 13
    case .typeType, .custom: isScrubbing ? 40 : 28
    }
  }

  var body: some View {
    let size = Self.size(for: icon, isScrubbing: isScrubbing)
    Group {
      switch icon {
      case .plain:
        Circle().fill(tint).shadow(color: .black.opacity(0.3), radius: 2, y: 1)
      case .typeType:
        TypeTypeSeekbarGlyph(tint: tint, hold: isScrubbing ? 1 : 0)
      case let .custom(url):
        LiveSeekbarRemoteIcon(url: url)
      }
    }
    .frame(width: size, height: size)
    .liveMotion(.quick, value: isScrubbing)
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }
}

struct LiveSeekbarRemoteIcon: View {
  let url: URL
  @State private var loaded: (url: URL, image: UIImage?)?

  var body: some View {
    Group {
      if let loaded, loaded.url == url, let image = loaded.image {
        LiveAnimatedImage(image: image)
      } else {
        TypeTypeSeekbarGlyph().opacity(loaded?.url == url ? 1 : 0)
      }
    }
    .task(id: url) {
      let image = await LiveAnimatedImageLoader.seekbarIcons.image(for: url)
      guard !Task.isCancelled else { return }
      loaded = (url, image)
    }
  }
}

struct LiveAnimatedImage: UIViewRepresentable {
  let image: UIImage

  func makeUIView(context: Context) -> UIImageView {
    let view = UIImageView()
    view.contentMode = .scaleAspectFit
    view.setContentHuggingPriority(.defaultLow, for: .horizontal)
    view.setContentHuggingPriority(.defaultLow, for: .vertical)
    view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    view.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
    return view
  }

  func updateUIView(_ view: UIImageView, context: Context) {
    if view.image !== image { view.image = image }
  }
}
