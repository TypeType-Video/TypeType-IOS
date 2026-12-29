import SwiftUI

// The foot of the screen: the timeline over the whole width, always there, right under the picture.
struct LiveWatchBar: View {
  @ObservedObject var controller: LivePlayerController
  @ObservedObject var scrub: LiveScrub
  let onLiveRewind: (LiveTwitchArchive, TimeInterval) -> Void

  static let height: CGFloat = 68

  var body: some View {
    VStack(spacing: 0) {
      if let handoff = controller.tvHandoff {
        LiveTVTimeline(handoff: handoff, icon: LiveSeekbarIcon(settings: controller.settings), tint: .primary)
      } else if controller.isLiveStream {
        LivePlayerLiveTrack(controller: controller, tint: .primary, onRewind: onLiveRewind)
          .liveText(.strong)
          .monospacedDigit()
      } else {
        LivePlaybackTimeline(controller: controller, scrub: scrub, tint: .primary)
        LiveTimelineCaption(controller: controller, scrub: scrub)
      }
    }
    .frame(height: Self.height, alignment: .top)
    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    .padding(.horizontal, LiveSpace.regular)
  }
}

// The bar and, when they are open, the chapters unrolled under it.
struct LiveWatchFoot: View {
  @ObservedObject var controller: LivePlayerController
  @ObservedObject var scrub: LiveScrub
  let showsBar: Bool
  let onLiveRewind: (LiveTwitchArchive, TimeInterval) -> Void

  var body: some View {
    VStack(spacing: 0) {
      if showsBar { LiveWatchBar(controller: controller, scrub: scrub, onLiveRewind: onLiveRewind) }
      if scrub.showsScenes {
        LiveScenesStrip(controller: controller) { scrub.showScenes(false) }
          .padding(.bottom, LiveSpace.small)
          .transition(.opacity.combined(with: .offset(y: -LiveSpace.wide)))
      }
    }
    .onChange(of: controller.displayedChapters.isEmpty) { _, none in if none { scrub.showScenes(false) } }
  }
}
