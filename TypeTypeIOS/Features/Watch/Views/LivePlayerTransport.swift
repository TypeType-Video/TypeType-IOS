import SwiftUI

struct LivePlayerTransport: View {
  @ObservedObject var controller: LivePlayerController
  @EnvironmentObject private var preferences: LiveAppPreferencesStore
  var playSize: CGFloat = 40
  var spacing: CGFloat = 36
  let onUse: () -> Void

  var body: some View {
    HStack(spacing: spacing) {
      if canSkip { skip(back: true) }
      Button {
        controller.togglePlayback()
        onUse()
      } label: {
        Image(systemName: controller.state == .playing ? "pause.fill" : "play.fill")
          .font(.system(size: playSize, weight: .semibold))
          .contentTransition(.symbolEffect(.replace))
          .frame(width: playSize * 1.8, height: playSize * 1.8)
          .contentShape(Circle())
      }
      .accessibilityLabel(controller.state == .playing ? "Pause" : "Play")
      .accessibilityIdentifier("live.player.play-pause")
      if canSkip { skip(back: false) }
    }
    .buttonStyle(LivePressStyle())
  }

  private var canSkip: Bool { !controller.isLiveStream && controller.duration > 0 }

  private var step: Int { preferences.preferences.playerDoubleTapSeekSeconds }

  private func skip(back: Bool) -> some View {
    Button {
      let target = controller.position + TimeInterval(back ? -step : step)
      controller.seek(to: min(max(target, 0), controller.duration))
      onUse()
    } label: {
      Image(systemName: symbol(back: back))
        .font(.system(size: playSize * 0.66, weight: .medium))
        .frame(width: 56, height: 56)
        .contentShape(Circle())
    }
    .accessibilityLabel(back ? Text("Back \(step) seconds") : Text("Forward \(step) seconds"))
    .accessibilityIdentifier(back ? "live.player.back" : "live.player.forward")
  }

  private func symbol(back: Bool) -> String {
    let name = back ? "gobackward" : "goforward"
    return [5, 10, 15, 30, 45, 60, 75, 90].contains(step) ? "\(name).\(step)" : name
  }
}

struct LivePressStyle: ButtonStyle {
  var scale: CGFloat = 0.88

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .scaleEffect(configuration.isPressed ? scale : 1)
      .liveMotion(.quick, value: configuration.isPressed)
  }
}
