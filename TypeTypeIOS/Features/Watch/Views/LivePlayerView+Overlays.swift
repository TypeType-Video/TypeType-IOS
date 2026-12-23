import SwiftUI

extension LivePlayerView {
  @ViewBuilder
  var seekFeedbackOverlay: some View {
    if let activeFeedback = seekFeedback {
      LivePlayerSeekHint(feedback: activeFeedback)
      .transition(.asymmetric(
        insertion: .opacity.animation(.easeOut(duration: 0.09)),
        removal: .opacity.animation(.easeOut(duration: 0.22))
      ))
      .task(id: activeFeedback.id) {
        try? await Task.sleep(for: .milliseconds(700))
        withAnimation(.easeOut(duration: 0.22)) {
          let pulse = activeFeedback.pulse
          if seekFeedback?.pulse == pulse {
            seekFeedback = nil
          }
        }
      }
      .accessibilityHidden(true)
    }
  }

  @ViewBuilder
  var gestureDebugHUD: some View {
    #if DEBUG
    VStack {
      Spacer()
      HStack {
        VStack(alignment: .leading, spacing: 2) {
          ForEach(
            Array(LivePlayerView.gestureLog.enumerated()),
            id: \.offset
          ) { _, entry in
            Text(entry)
              .font(.system(size: 9, weight: .medium).monospaced())
              .foregroundStyle(.yellow)
          }
        }
        .padding(LiveSpace.tight)
        Spacer()
      }
    }
    .allowsHitTesting(false)
    #endif
  }

  @ViewBuilder
  var speedBoostOverlay: some View {
    if let rate = speedBoostRate {
      VStack {
        Text(String(format: rate.truncatingRemainder(dividingBy: 1) == 0 ? "%.0fx" : "%.1fx", rate))
          .font(.callout.weight(.bold))
          .monospacedDigit()
          .foregroundStyle(.white)
          .padding(.horizontal, LiveSpace.regular)
          .padding(.vertical, LiveSpace.tight)
          .background(.black.opacity(0.72), in: Capsule())
          .padding(.top, LiveSpace.small)
        Text(
          "\(LivePlaybackChapterNavigator.clockText(seconds: Int(controller.position)))"
            + " / \(LivePlaybackChapterNavigator.clockText(seconds: Int(controller.duration)))"
        )
        .liveText(.detail).fontWeight(.semibold)
        .monospacedDigit()
        .foregroundStyle(.white)
        .padding(.horizontal, LiveSpace.small)
        .padding(.vertical, LiveSpace.hair)
        .background(.black.opacity(0.72), in: Capsule())
        .padding(.top, LiveSpace.tight)
        Spacer()
      }
      .frame(maxWidth: .infinity)
      .transition(.opacity)
    }
  }

  var playbackStatusAccessibilityElement: some View {
    Color.clear
      .frame(width: 1, height: 1)
      .allowsHitTesting(false)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel("Playback status")
      .accessibilityIdentifier("live.player.container")
      .accessibilityValue(controller.accessibilityStatus)
  }

  var playbackPositionAccessibilityElement: some View {
    Color.clear
      .frame(width: 1, height: 1)
      .allowsHitTesting(false)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel("Playback position")
      .accessibilityIdentifier("live.player.position")
      .accessibilityValue(
        "\(Int(controller.position.rounded(.down)))"
      )
  }

  // The details centre where the play button, the spinner and the error card also sit.
  var showsAudioOnlyDetails: Bool {
    switch controller.state {
    case .ready, .playing, .paused:
      !nativeControls.visible || controller.nativePlayback == nil
    case .idle, .loading, .failed:
      false
    }
  }

  @ViewBuilder
  var statusOverlay: some View {
    switch controller.state {
    case .idle, .loading:
      if !isMini { LivePlayerWaiting(posterURL: posterURL, notice: controller.providerBlock).transition(.opacity) }
    case let .failed(message):
      if !isMini {
        LivePlayerFailureView(controller: controller, coordinator: coordinator, dependencies: dependencies, posterURL: posterURL, message: message)
      }
    case .ready, .playing, .paused:
      EmptyView()
    }
  }
}
