import SwiftUI

struct LiveTimeline: View {
  let position: TimeInterval
  let duration: TimeInterval
  var starts: [TimeInterval] = []
  var windows: [LiveSponsorBlockWindow] = []
  let icon: LiveSeekbarIcon
  let isScrubbing: Bool
  var tint: Color = .white
  let onScrub: (_ target: TimeInterval, _ isFine: Bool) -> Void
  let onScrubEnded: (TimeInterval) -> Void
  let onScrubCancelled: () -> Void

  // The thumb leans the way the finger goes, and stands up again when it stops.
  @State private var lean: Double = 0
  @State private var grip = LiveTimelineGrip()
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  static let height: CGFloat = 40

  var body: some View {
    GeometryReader { proxy in
      let width = proxy.size.width
      let thumb = LiveSeekbarThumb.size(for: icon, isScrubbing: isScrubbing)
      let head = width * LiveTimelineMath.fraction(of: position, in: duration)
      ZStack(alignment: .leading) {
        LiveTimelineTrack(
          position: position, duration: duration, starts: starts, windows: windows, tint: tint, height: isScrubbing ? 10 : 6
        )
        LiveSeekbarThumb(icon: icon, isScrubbing: isScrubbing, tint: tint)
          .opacity(duration > 0 ? 1 : 0)
          .rotationEffect(.degrees(lean), anchor: .bottom)
          .offset(x: min(max(head - thumb / 2, 0), max(width - thumb, 0)))
      }
      .frame(width: width, height: proxy.size.height)
      .contentShape(Rectangle())
      .gesture(
        DragGesture(minimumDistance: 0)
          .onChanged { drag in
            if let target = follow(drag, in: proxy.size) {
              if !reduceMotion { lean = LiveTimelineMath.lean(velocity: drag.velocity.width) }
              onScrub(target, grip.isFine)
            } else if isScrubbing {
              lean = 0
              onScrubCancelled()
            }
          }
          .onEnded { drag in
            let target = follow(drag, in: proxy.size)
            grip = LiveTimelineGrip()
            lean = 0
            if let target { onScrubEnded(target) } else { onScrubCancelled() }
          }
      )
    }
    .frame(height: Self.height)
    .liveMotion(.quick, value: isScrubbing)
    .liveMotion(.natural, value: lean)
    .task(id: position) {
      guard lean != 0 else { return }
      try? await Task.sleep(for: .milliseconds(90))
      if !Task.isCancelled { lean = 0 }
    }
    .accessibilityElement()
    .accessibilityLabel("Playback position")
    .accessibilityValue(spoken)
    .accessibilityAdjustableAction { direction in
      switch direction {
      case .increment: onScrubEnded(min(position + 10, duration))
      case .decrement: onScrubEnded(max(position - 10, 0))
      @unknown default: break
      }
    }
  }

  private func follow(_ drag: DragGesture.Value, in size: CGSize) -> TimeInterval? {
    grip.move(to: drag.location, translation: drag.translation, width: size.width, height: size.height, duration: duration)
  }

  private var spoken: String {
    let now = LivePlaybackChapterNavigator.clockText(seconds: Int(position))
    let end = LivePlaybackChapterNavigator.clockText(seconds: Int(duration))
    return String(localized: "\(now) of \(end)")
  }
}
