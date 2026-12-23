import SwiftUI

struct LiveShortSurface: View {
  @ObservedObject var controller: LivePlayerController

  var body: some View {
    ZStack {
      video.opacity(showsVideo ? 1 : 0)
      switch controller.state {
      case .loading, .idle:
        // The picture of the Short is already there: the wheel only comes when it lasts.
        ProgressView()
          .controlSize(.large)
          .tint(.white)
          .transition(.asymmetric(insertion: .opacity.animation(LiveMotion.quick.current.delay(0.6)), removal: .opacity))
      case .paused:
        Image(systemName: "play.fill")
          .font(.system(size: 56))
          .foregroundStyle(.white)
          .shadow(color: .black.opacity(0.45), radius: 8)
          .transition(.opacity.combined(with: .scale(scale: 1.2)))
      case let .failed(message):
        failure(message)
      case .ready, .playing:
        EmptyView()
      }
    }
    .liveMotion(.quick, value: controller.state)
  }

  private var showsVideo: Bool {
    switch controller.state {
    case .playing, .paused, .ready: true
    case .loading: controller.position > 0
    case .idle, .failed: false
    }
  }

  // This surface leaves picture in picture alone: a Short stops when its page goes.
  @ViewBuilder
  private var video: some View {
    if let playback = controller.nativePlayback {
      LiveNativeVideoView(playback: playback, controller: controller, surface: .short)
        .allowsHitTesting(false)
    } else if controller.preparation != nil {
      LivePlayerLayerView(player: controller.player, controller: controller, showsSystemControls: false)
        .allowsHitTesting(false)
    }
  }

  private func failure(_ message: String) -> some View {
    ZStack {
      Color.black.opacity(0.66)
      VStack(spacing: LiveSpace.small) {
        LiveLittleTelevision(state: .snow, size: 88)
        Text(message).liveText(.strong).multilineTextAlignment(.center)
        Button("Try again") { controller.retry() }.liveProminentButton()
      }
      .foregroundStyle(.white)
      .padding(LiveSpace.section)
    }
  }
}
