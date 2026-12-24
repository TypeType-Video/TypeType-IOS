import SwiftUI

struct LiveFullscreenBar: View {
  @ObservedObject var controller: LivePlayerController
  @ObservedObject var scrub: LiveScrub
  let onLiveRewind: (LiveTwitchArchive, TimeInterval) -> Void
  let onHold: (Bool) -> Void

  static let height: CGFloat = 88
  static let scenesHeight: CGFloat = 132

  var body: some View {
    VStack(spacing: 0) {
      if controller.isLiveStream {
        LivePlayerLiveTrack(controller: controller, onHold: onHold, onRewind: onLiveRewind)
      } else {
        LivePlaybackTimeline(controller: controller, scrub: scrub, onHold: onHold)
        LiveTimelineCaption(controller: controller, scrub: scrub)
      }
      if scrub.showsScenes {
        LiveScenesStrip(controller: controller, gutter: 0) { scrub.showScenes(false) }
          .frame(height: Self.scenesHeight - LiveSpace.tight, alignment: .top)
          .padding(.top, LiveSpace.tight)
          .transition(.move(edge: .bottom).combined(with: .opacity))
      }
    }
    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    .padding(.horizontal, LiveSpace.regular)
    .padding(.bottom, LiveSpace.small)
    .background(alignment: .bottom) {
      LinearGradient(
        stops: [.init(color: .clear, location: 0), .init(color: .black.opacity(0.55), location: 0.5), .init(color: .black.opacity(0.85), location: 1)],
        startPoint: .top, endPoint: .bottom
      )
        .padding(.horizontal, -200)
        .padding(.top, -LiveSpace.section)
        .allowsHitTesting(false)
    }
  }
}

struct LiveFullscreenTitle: View {
  @ObservedObject var controller: LivePlayerController

  var body: some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(controller.stream?.title ?? controller.video.title).liveText(.title).lineLimit(1)
      Text(controller.stream?.uploaderName ?? controller.video.uploaderName).liveText(.detail).lineLimit(1).opacity(0.75)
    }
    .padding(.leading, LiveSpace.tight)
    .frame(minHeight: LiveTarget.minimum)
    .accessibilityElement(children: .combine)
  }
}

// The time so far, the chapter being watched, the time left. The chapter opens the scenes.
struct LiveTimelineCaption: View {
  @ObservedObject var controller: LivePlayerController
  @ObservedObject var scrub: LiveScrub

  static let height: CGFloat = 28

  var body: some View {
    let position = scrub.position ?? controller.position
    HStack(spacing: LiveSpace.small) {
      Text(LivePlaybackChapterNavigator.clockText(seconds: Int(position))).contentTransition(.identity)
      Spacer(minLength: 0)
      if !controller.displayedChapters.isEmpty { chapter(at: position) }
      Spacer(minLength: 0)
      Text(verbatim: "−" + LivePlaybackChapterNavigator.clockText(seconds: Int(max(controller.duration - position, 0))))
        .contentTransition(.identity)
        .accessibilityLabel(Text("\(LivePlaybackChapterNavigator.clockText(seconds: Int(max(controller.duration - position, 0)))) left"))
    }
    .liveText(.strong)
    .monospacedDigit()
    .opacity(controller.duration > 0 ? 1 : 0)
    .frame(height: Self.height)
  }

  private func chapter(at position: TimeInterval) -> some View {
    Button { scrub.showScenes(!scrub.showsScenes) } label: {
      HStack(spacing: LiveSpace.hair) {
        Text(verbatim: controller.chapter(at: position)?.title ?? String(localized: "Chapters"))
          .lineLimit(1)
          .contentTransition(.opacity)
        Image(systemName: scrub.showsScenes ? "xmark.circle.fill" : "chevron.down")
          .imageScale(scrub.showsScenes ? .large : .small)
          .contentTransition(.symbolEffect(.replace))
      }
      .padding(.vertical, LiveSpace.small)
      .padding(.horizontal, LiveSpace.small)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(scrub.showsScenes ? "Close chapters" : "Chapters")
    .accessibilityValue(Text(verbatim: controller.chapter(at: position)?.title ?? ""))
    .accessibilityIdentifier("live.player.chapters.open")
  }
}
