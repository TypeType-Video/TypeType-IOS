import SwiftUI

// The timeline of a recorded video, tied to its player.
struct LivePlaybackTimeline: View {
  @ObservedObject var controller: LivePlayerController
  @ObservedObject var scrub: LiveScrub
  var tint: Color = .white
  var onHold: (Bool) -> Void = { _ in }

  var body: some View {
    LiveTimeline(
      position: scrub.position ?? controller.position,
      duration: controller.duration,
      starts: controller.availableChapters.map { TimeInterval($0.startTimeSeconds) },
      windows: controller.visibleSponsorBlockWindows,
      icon: LiveSeekbarIcon(settings: controller.settings),
      isScrubbing: scrub.isActive,
      tint: tint,
      onScrub: { target, isFine in
        if !scrub.isActive { onHold(true) }
        scrub.move(to: target, isFine: isFine)
      },
      onScrubEnded: { target in
        controller.seek(to: target)
        scrub.end()
        onHold(false)
      },
      onScrubCancelled: {
        guard scrub.isActive else { return }
        scrub.end()
        onHold(false)
      }
    )
    .modifier(LiveChapterFeel(chapter: scrub.position.flatMap { controller.chapter(at: $0)?.id }))
    // Nothing to move through yet.
    .opacity(controller.duration > 0 ? 1 : 0.35)
    .allowsHitTesting(controller.duration > 0)
    .liveMotion(.quick, value: controller.duration > 0)
    .accessibilityIdentifier("live.player.timeline")
  }
}

extension LivePlayerController {
  func chapter(at position: TimeInterval) -> LivePlaybackChapter? {
    let chapters = displayedChapters
    return LivePlaybackChapterNavigator.currentIndex(in: chapters, at: position).map { chapters[$0] }
  }
}
