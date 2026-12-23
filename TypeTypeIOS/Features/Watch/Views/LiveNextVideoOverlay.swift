import SwiftUI

// The end of a session: what comes next takes the place of the last picture, with the time left and a way to stay.
struct LiveNextVideoOverlay: View {
  @ObservedObject var coordinator: LivePlaybackCoordinator
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    ZStack(alignment: .bottom) {
      if let next = coordinator.upcoming, let left = coordinator.autoplayCountdownRemaining {
        backdrop(next).transition(.opacity)
        card(next, left: left)
          .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
      }
    }
    .liveMotion(.ample, value: coordinator.upcoming?.url)
  }

  // The screen lights up again with what follows, dimmed enough for the words over it.
  private func backdrop(_ next: LiveVideoItem) -> some View {
    Color.black
      .overlay { LiveRemoteImage(url: next.thumbnail, contentMode: .fill) }
      // Thumbnails often carry words: they blur out where ours are written.
      .overlay { LiveRemoteImage(url: next.thumbnail, contentMode: .fill).blur(radius: 24).mask(shade(from: 0.2, to: 0.5)) }
      .overlay { shade(from: 0, to: 0.75).opacity(0.8) }
      .clipped()
      .accessibilityHidden(true)
  }

  private func shade(from start: Double, to end: Double) -> LinearGradient {
    LinearGradient(
      stops: [.init(color: .clear, location: start), .init(color: .black, location: end)], startPoint: .top, endPoint: .bottom
    )
  }

  private func card(_ next: LiveVideoItem, left: Int) -> some View {
    VStack(alignment: .leading, spacing: LiveSpace.small) {
      VStack(alignment: .leading, spacing: 2) {
        Text("Up next in \(left) s")
          .liveText(.detail)
          .monospacedDigit()
          .contentTransition(.numericText(countsDown: true))
          .foregroundStyle(.white.opacity(0.8))
        Text(next.title)
          .liveText(.title)
          .lineLimit(2)
          .fixedSize(horizontal: false, vertical: true)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      HStack(spacing: LiveSpace.tight) {
        Button("Stay here") { coordinator.cancelAutoplayCountdown() }
          .buttonStyle(LiveNextButtonStyle(isMain: false))
          .accessibilityIdentifier("live.player.next.stay")
        Button("Play now") { coordinator.skipAutoplayCountdown() }
          .buttonStyle(LiveNextButtonStyle(isMain: true))
          .accessibilityIdentifier("live.player.next.play")
      }
    }
    .foregroundStyle(.white)
    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    .padding(LiveSpace.regular)
    .frame(maxWidth: 480)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("live.player.autoplay-countdown")
  }
}

private struct LiveNextButtonStyle: ButtonStyle {
  let isMain: Bool

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .liveText(.strong)
      .foregroundStyle(isMain ? .black : .white)
      .frame(maxWidth: .infinity, minHeight: LiveTarget.minimum)
      .background(isMain ? AnyShapeStyle(.white) : AnyShapeStyle(.white.opacity(0.18)), in: Capsule())
      .opacity(configuration.isPressed ? 0.7 : 1)
      .contentShape(Capsule())
  }
}
