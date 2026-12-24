import SwiftUI

// The chapters as the scenes of a film: a picture, a name, a length, and the one being watched lit up.
struct LiveScenesStrip: View {
  @ObservedObject var controller: LivePlayerController
  var gutter: CGFloat = LiveSpace.regular
  let onClose: () -> Void

  var body: some View {
    let scenes = controller.displayedChapters
    let current = controller.currentDisplayedChapter?.id
    ScrollViewReader { proxy in
      ScrollView(.horizontal, showsIndicators: false) {
        HStack(alignment: .top, spacing: LiveSpace.small) {
          ForEach(Array(scenes.enumerated()), id: \.element.id) { index, scene in
            let end = index + 1 < scenes.count ? TimeInterval(scenes[index + 1].startTimeSeconds) : controller.duration
            LiveSceneCard(
              scene: scene,
              length: max(end - TimeInterval(scene.startTimeSeconds), 0),
              played: scene.id == current ? played(of: scene, until: end) : nil,
              frame: storyboard?.frame(at: TimeInterval(scene.startTimeSeconds) + 1)
            ) {
              controller.seek(to: LivePlaybackChapterNavigator.seekTarget(for: scene))
              onClose()
            }
            .id(scene.id)
          }
        }
        .padding(.horizontal, gutter)
      }
      .onAppear { if let current { proxy.scrollTo(current, anchor: .center) } }
      .onChange(of: current) { _, scene in
        guard let scene else { return }
        withAnimation(LiveMotion.natural.current) { proxy.scrollTo(scene, anchor: .center) }
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel("Chapters")
    .accessibilityIdentifier("live.video.chapters")
    .accessibilityAction(.escape, onClose)
  }

  private var storyboard: LivePlaybackPreviewFrames? {
    LivePlaybackPreviewFrames.best(controller.stream?.previewFrames ?? [])
  }

  private func played(of scene: LivePlaybackChapter, until end: TimeInterval) -> CGFloat {
    let start = TimeInterval(scene.startTimeSeconds)
    return LiveTimelineMath.fraction(of: controller.position - start, in: end - start)
  }
}

private struct LiveSceneCard: View {
  let scene: LivePlaybackChapter
  let length: TimeInterval
  let played: CGFloat?
  let frame: LivePlaybackStoryboardFrame?
  let action: () -> Void
  @Environment(\.themePalette) private var palette

  private static let width: CGFloat = 136
  private var isCurrent: Bool { played != nil }

  var body: some View {
    Button(action: action) {
      VStack(alignment: .leading, spacing: 6) {
        picture
          .frame(width: Self.width, height: Self.width * 9 / 16)
          .overlay(alignment: .bottom) {
            if let played {
              GeometryReader { proxy in
                Rectangle().fill(palette.accent).frame(width: proxy.size.width * played)
              }
              .frame(height: 3)
            }
          }
          .clipShape(RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous))
          .overlay {
            RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous)
              .strokeBorder(palette.accent, lineWidth: isCurrent ? 2 : 0)
          }
        VStack(alignment: .leading, spacing: 1) {
          Text(verbatim: scene.title)
            .liveText(.strong)
            .lineLimit(1)
          Text(LivePlaybackChapterNavigator.clockText(seconds: Int(length)))
            .liveText(.detail)
            .monospacedDigit()
            .opacity(0.66)
        }
        .frame(width: Self.width, alignment: .leading)
      }
      .opacity(isCurrent ? 1 : 0.78)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityElement(children: .ignore)
    .accessibilityAddTraits(isCurrent ? [.isButton, .isSelected] : .isButton)
    .accessibilityLabel("Chapter \(LivePlaybackChapterNavigator.timeText(for: scene)), \(scene.title)")
    .accessibilityHint("Seeks to this chapter")
  }

  @ViewBuilder private var picture: some View {
    if let url = scene.previewURL.flatMap(URL.init(string:)) {
      LiveRemoteImage(url: url)
    } else if let frame {
      LiveStoryboardTile(frame: frame, width: Self.width)
    } else {
      ZStack {
        Rectangle().fill(.primary.opacity(0.08))
        Text(LivePlaybackChapterNavigator.timeText(for: scene)).liveText(.title).monospacedDigit().opacity(0.7)
      }
    }
  }
}
