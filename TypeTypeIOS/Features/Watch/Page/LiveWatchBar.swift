import SwiftUI

// The foot of the screen: the timeline over the whole width, always there, right under the picture.
struct LiveWatchBar: View {
  @ObservedObject var controller: LivePlayerController
  @ObservedObject var scrub: LiveScrub
  @Binding var showsScenes: Bool
  let onLiveRewind: (LiveTwitchArchive, TimeInterval) -> Void

  static let height: CGFloat = 68

  var body: some View {
    VStack(spacing: 0) {
      if controller.isLiveStream {
        LivePlayerLiveTrack(controller: controller, tint: .primary, onRewind: onLiveRewind)
          .liveText(.strong)
          .monospacedDigit()
      } else {
        LivePlaybackTimeline(controller: controller, scrub: scrub, tint: .primary)
        LiveTimelineCaption(controller: controller, scrub: scrub, showsScenes: $showsScenes)
      }
    }
    .frame(height: Self.height, alignment: .top)
    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    .padding(.horizontal, LiveSpace.regular)
  }
}
