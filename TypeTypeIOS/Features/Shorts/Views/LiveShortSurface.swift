import SwiftUI

struct LiveShortSurface: View {
  @ObservedObject var controller: LivePlayerController

  var body: some View {
    ZStack {
      video.opacity(showsVideo ? 1 : 0)
      switch controller.state {
      case .loading, .idle:
        ProgressView()
          .controlSize(.large)
          .tint(.white)
      case .paused:
        Image(systemName: "play.fill")
          .font(.system(size: 54))
          .foregroundStyle(.white.opacity(0.9))
          .shadow(radius: 8)
          .transition(.opacity.combined(with: .scale(scale: 1.2)))
      case let .failed(message):
        failure(message)
      case .ready, .playing:
        EmptyView()
      }
    }
    .animation(.snappy(duration: 0.18), value: controller.state)
  }

  private var showsVideo: Bool {
    switch controller.state {
    case .playing, .paused, .ready: true
    case .loading: controller.position > 0
    case .idle, .failed: false
    }
  }

  // The "mini" surface leaves picture in picture alone: a Short stops when its page goes.
  @ViewBuilder
  private var video: some View {
    if let playback = controller.nativePlayback {
      LiveNativeVideoView(playback: playback, controller: controller, surface: .mini)
        .allowsHitTesting(false)
    } else if controller.preparation != nil {
      LivePlayerLayerView(player: controller.player, controller: controller, showsSystemControls: false)
        .allowsHitTesting(false)
    }
  }

  private func failure(_ message: String) -> some View {
    VStack(spacing: 12) {
      Text(message).font(.footnote).multilineTextAlignment(.center)
      Button("Try again") { controller.retry() }.buttonStyle(.bordered)
    }
    .foregroundStyle(.white)
    .padding(18)
    .background(.black.opacity(0.8), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    .padding(24)
  }
}

struct LiveShortProgress: View {
  @ObservedObject var controller: LivePlayerController
  @State private var dragged: Double?

  var body: some View {
    GeometryReader { proxy in
      let progress = dragged ?? (controller.duration > 0 ? controller.position / controller.duration : 0)
      ZStack(alignment: .leading) {
        Capsule().fill(.white.opacity(0.3))
        Capsule().fill(.white).frame(width: proxy.size.width * min(max(progress, 0), 1))
      }
      .frame(height: dragged == nil ? 3 : 6)
      .frame(maxHeight: .infinity)
      .contentShape(Rectangle())
      .highPriorityGesture(
        DragGesture(minimumDistance: 4)
          .onChanged { dragged = min(max($0.location.x / max(proxy.size.width, 1), 0), 1) }
          .onEnded { _ in
            if let dragged { controller.seek(to: dragged * controller.duration) }
            dragged = nil
          }
      )
    }
    .frame(height: 24)
    .animation(.snappy(duration: 0.15), value: dragged == nil)
    .accessibilityElement()
    .accessibilityLabel("Playback position")
    .accessibilityValue(Text(verbatim: Duration.seconds(controller.position).formatted(.time(pattern: .minuteSecond))))
    .accessibilityAdjustableAction { direction in
      controller.seek(to: controller.position + (direction == .increment ? 5 : -5))
    }
  }
}
