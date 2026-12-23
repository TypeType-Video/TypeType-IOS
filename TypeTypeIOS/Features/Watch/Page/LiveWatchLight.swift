import AVFoundation
import SwiftUI

// The picture lights the page under it, as a screen lights a dark room. The colours are those of the frame on
// screen, read every two seconds, and each one melts into the next.
@MainActor
final class LiveWatchLight: ObservableObject {
  struct Source: Equatable {
    let controller: ObjectIdentifier
    let poster: URL?
    let isLit: Bool

    @MainActor init(controller: LivePlayerController, poster: URL?, isLit: Bool) {
      self.controller = ObjectIdentifier(controller)
      self.poster = poster
      self.isLit = isLit
    }
  }

  @Published private(set) var colors: [LiveLightColor] = []

  func follow(
    _ controller: LivePlayerController, poster: URL?, isLit: Bool, still: Bool, pipeline: TypeTypeImagePipeline
  ) async {
    guard isLit else { return }
    if colors.isEmpty, let url = LiveImageURLResolver.resolve(poster),
      let image = await pipeline.image(for: url, maxPixelSize: 160)?.cgImage {
      show(LiveLightSampler.colors(of: image))
    }
    guard !still, #available(iOS 17.4, *) else { return }
    while !Task.isCancelled {
      try? await Task.sleep(for: .seconds(2))
      guard !Task.isCancelled, controller.state == .playing, !controller.audioOnly,
        let frame = controller.nativePlayback?.player.videoLayer.sampleBufferRenderer.displayedPixelBuffer()
      else { continue }
      let picture = LiveLightFrame(buffer: frame)
      show(await Task.detached(priority: .utility) { LiveLightSampler.colors(of: picture.buffer) }.value)
    }
  }

  private func show(_ next: [LiveLightColor]?) {
    guard let next, !next.isEmpty else { return }
    let moved = colors.count != next.count || zip(colors, next).contains { $0.distance(to: $1) > 0.06 }
    if moved { colors = next }
  }
}

// Read once, never written: safe to hand to another thread.
private struct LiveLightFrame: @unchecked Sendable {
  let buffer: CVPixelBuffer
}

// The wall behind the page. The strip under the picture draws the same wall again, so that what scrolls goes behind it.
struct LiveRoom: View {
  @ObservedObject var light: LiveWatchLight
  let videoFrame: CGRect
  // Next to a column of its own, the light dies out before reaching it.
  var isSplit = false
  @Environment(\.colorScheme) private var colorScheme

  static let reach: CGFloat = 460

  private static func fall(from edge: CGFloat) -> [LiveLightLayer.Stop] {
    [(0, 0), (edge * 0.94, 0), (edge, 1), (edge + (1 - edge) * 0.45, 0.58), (1, 0)]
  }

  var body: some View {
    ZStack(alignment: .top) {
      LiveThemeBackground()
      LiveLightLayer(
        colors: light.colors.map { $0.roomTone(isDark: colorScheme == .dark).uiColor },
        // Light falls from the picture: nothing above its lower edge.
        fall: Self.fall(from: videoFrame.maxY / (videoFrame.maxY + Self.reach))
      )
      .frame(height: videoFrame.maxY + Self.reach)
      .frame(maxWidth: isSplit ? videoFrame.maxX : .infinity)
      .mask {
        LinearGradient(
          stops: [.init(color: .black, location: 0.7), .init(color: isSplit ? .clear : .black, location: 1)],
          startPoint: .leading, endPoint: .trailing
        )
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }
}

// What an upright picture leaves empty at its sides. It meets the light of the page at the lower edge.
struct LiveSideLight: View {
  @ObservedObject var light: LiveWatchLight

  var body: some View {
    LiveLightLayer(
      colors: light.colors.map { $0.roomTone(isDark: true).uiColor }, fall: [(0, 0.4), (1, 1)]
    )
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }
}

// The same wall, seen only where the bar lies, with a short shade under it for what scrolls behind.
struct LiveRoomFoot: View {
  let light: LiveWatchLight
  let videoFrame: CGRect
  var isSplit = false

  var body: some View {
    GeometryReader { proxy in
      let height = proxy.size.height + LiveSpace.regular
      LiveRoom(light: light, videoFrame: videoFrame, isSplit: isSplit)
        .frame(height: videoFrame.maxY + LiveRoom.reach)
        .offset(y: -videoFrame.maxY)
        .frame(height: height, alignment: .top)
        .clipped()
        .mask {
          VStack(spacing: 0) {
            Rectangle()
            LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: LiveSpace.regular)
          }
        }
    }
    .allowsHitTesting(false)
  }
}
