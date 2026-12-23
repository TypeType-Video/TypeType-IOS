import SwiftUI

// A thin line while the Short plays. Held, the little television comes out and the time is read in large.
struct LiveShortProgress: View {
  @ObservedObject var controller: LivePlayerController
  @ObservedObject var scrub: LiveScrub

  static let height: CGFloat = 32

  var body: some View {
    GeometryReader { proxy in
      let position = scrub.position ?? controller.position
      let played = proxy.size.width * LiveTimelineMath.fraction(of: position, in: controller.duration)
      ZStack(alignment: .leading) {
        Capsule().fill(.white.opacity(0.3)).frame(height: scrub.isActive ? 6 : 3)
        Capsule().fill(.white).frame(width: played, height: scrub.isActive ? 6 : 3)
        if scrub.isActive {
          let thumb = LiveSeekbarThumb.size(for: icon, isScrubbing: true)
          LiveSeekbarThumb(icon: icon, isScrubbing: true)
            .offset(x: min(max(played - thumb / 2, 0), proxy.size.width - thumb))
            .transition(.scale(scale: 0.3).combined(with: .opacity))
        }
      }
      .frame(maxHeight: .infinity)
      .contentShape(Rectangle())
      .highPriorityGesture(
        DragGesture(minimumDistance: 6)
          .onChanged { drag in
            // Upwards, the finger turns the page.
            guard scrub.isActive || abs(drag.translation.width) > abs(drag.translation.height) else { return }
            scrub.move(to: LiveTimelineMath.position(at: drag.location.x, width: proxy.size.width, duration: controller.duration))
          }
          .onEnded { _ in
            if let target = scrub.position { controller.seek(to: target) }
            scrub.end()
          }
      )
    }
    .frame(height: Self.height)
    .liveMotion(.quick, value: scrub.isActive)
    .accessibilityElement()
    .accessibilityLabel("Playback position")
    .accessibilityValue(Text(verbatim: LivePlaybackChapterNavigator.clockText(seconds: Int(controller.position))))
    .accessibilityAdjustableAction { direction in
      controller.seek(to: controller.position + (direction == .increment ? 5 : -5))
    }
  }

  private var icon: LiveSeekbarIcon { LiveSeekbarIcon(settings: controller.settings) }
}

struct LiveShortClock: View {
  @ObservedObject var controller: LivePlayerController
  @ObservedObject var scrub: LiveScrub

  var body: some View {
    if let position = scrub.position {
      (Text(verbatim: LivePlaybackChapterNavigator.clockText(seconds: Int(position)))
        + Text(verbatim: " / " + LivePlaybackChapterNavigator.clockText(seconds: Int(controller.duration))).foregroundColor(.white.opacity(0.6)))
        .liveText(.page)
        .monospacedDigit()
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.5), radius: 8)
        .transition(.opacity)
        .accessibilityHidden(true)
    }
  }
}
