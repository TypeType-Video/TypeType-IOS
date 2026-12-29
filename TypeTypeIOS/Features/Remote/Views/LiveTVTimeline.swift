import SwiftUI

// The timeline of the page, showing and moving the video on the TV.
struct LiveTVTimeline: View {
  @ObservedObject var handoff: LiveTVHandoff
  let icon: LiveSeekbarIcon
  var tint: Color = .white
  @State private var target: TimeInterval?

  var body: some View {
    TimelineView(.periodic(from: .now, by: 1)) { context in
      let position = target ?? handoff.position(at: context.date)
      VStack(spacing: 0) {
        LiveTimeline(
          position: position, duration: handoff.duration, icon: icon, isScrubbing: target != nil, tint: tint,
          onScrub: { seconds, _ in target = seconds },
          onScrubEnded: { seconds in
            handoff.seek(to: seconds)
            target = nil
          },
          onScrubCancelled: { target = nil }
        )
        .opacity(handoff.duration > 0 ? 1 : 0.35)
        .accessibilityIdentifier("live.player.tv.position")
        caption(position)
      }
    }
    .allowsHitTesting(handoff.duration > 0)
    .liveMotion(.quick, value: handoff.duration > 0)
  }

  private func caption(_ position: TimeInterval) -> some View {
    HStack {
      Text(LivePlaybackChapterNavigator.clockText(seconds: Int(position)))
      Spacer(minLength: 0)
      Text(verbatim: "−" + LivePlaybackChapterNavigator.clockText(seconds: Int(max(handoff.duration - position, 0))))
    }
    .liveText(.strong)
    .monospacedDigit()
    .opacity(handoff.duration > 0 ? 1 : 0)
    .frame(height: LiveTimelineCaption.height)
    .accessibilityHidden(true)
  }
}
