import SwiftUI

// While the timeline is held, the film unrolls over the picture: the whole video as a strip, and the moment under the
// finger enlarged above it.
struct LiveScrubPreview: View {
  @ObservedObject var controller: LivePlayerController
  @ObservedObject var scrub: LiveScrub
  let isFullscreen: Bool
  var sideInset: CGFloat = 0

  var body: some View {
    ZStack {
      if let position = scrub.position {
        LinearGradient(colors: [.black.opacity(0.35), .black.opacity(0.8)], startPoint: .top, endPoint: .bottom)
        GeometryReader { proxy in
          let gutter = LiveSpace.regular + (isFullscreen ? sideInset : 0)
          let line = max(proxy.size.width - gutter * 2, 1)
          VStack(alignment: .leading, spacing: LiveSpace.tight) {
            Spacer(minLength: 0)
            moment(at: position, width: isFullscreen ? 200 : 152, line: line)
            strip(at: position, width: line, height: isFullscreen ? 44 : 32)
          }
          .padding(.horizontal, gutter)
          .padding(.bottom, isFullscreen ? LiveFullscreenBar.height : LiveSpace.tight)
        }
      }
    }
    .transition(.opacity)
    .liveMotion(.quick, value: scrub.isActive)
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }

  private var frames: LivePlaybackPreviewFrames? { LivePlaybackPreviewFrames.best(controller.stream?.previewFrames ?? []) }

  @ViewBuilder private func strip(at position: TimeInterval, width: CGFloat, height: CGFloat) -> some View {
    if let frames {
      LiveFilmStrip(frames: frames, duration: controller.duration, width: width, height: height, position: position)
    } else {
      LiveTimeRuler(
        duration: controller.duration,
        starts: controller.availableChapters.map { TimeInterval($0.startTimeSeconds) },
        width: width, height: height + LiveSpace.small, position: position
      )
    }
  }

  private func moment(at position: TimeInterval, width: CGFloat, line: CGFloat) -> some View {
    let x = line * LiveTimelineMath.fraction(of: position, in: controller.duration)
    let leads = x < line / 2
    let lead = frames == nil ? LiveSpace.wide : width / 2
    return HStack(spacing: LiveSpace.small) {
      if !leads { words(at: position, alignment: .trailing) }
      if let frame = frames?.frame(at: position) {
        LiveStoryboardTile(frame: frame, width: width)
          .clipShape(RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous))
          .shadow(color: .black.opacity(0.4), radius: 10, y: 4)
      }
      if leads { words(at: position, alignment: .leading) }
    }
    .frame(width: line, alignment: leads ? .leading : .trailing)
    // The enlarged frame stays over the finger; only its words change side.
    .offset(x: leads ? min(max(x - lead, 0), line / 2) : -min(max(line - x - lead, 0), line / 2))
  }

  private func words(at position: TimeInterval, alignment: HorizontalAlignment) -> some View {
    VStack(alignment: alignment, spacing: 2) {
      Text(LivePlaybackChapterNavigator.clockText(seconds: Int(position))).liveText(frames == nil ? .page : .section).monospacedDigit()
      if let chapter = controller.chapter(at: position) {
        Text(verbatim: chapter.title).liveText(.strong).lineLimit(2).multilineTextAlignment(leading(alignment))
      }
      if scrub.isFine { Text("Fine seeking").liveText(.detail).opacity(0.8) }
    }
    .foregroundStyle(.white)
    .dynamicTypeSize(...DynamicTypeSize.xLarge)
  }

  private func leading(_ alignment: HorizontalAlignment) -> TextAlignment { alignment == .leading ? .leading : .trailing }
}
