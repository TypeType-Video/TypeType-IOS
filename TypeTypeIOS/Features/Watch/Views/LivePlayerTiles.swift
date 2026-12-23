import SwiftUI

// What is switched with one touch. Everything here answers at once, over the video still playing.
struct LivePlayerTiles: View {
  @ObservedObject var controller: LivePlayerController
  @ObservedObject var coordinator: LivePlaybackCoordinator
  @Binding var cinemaMode: Bool
  let onPictureInPicture: (() -> Void)?
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  var body: some View {
    LazyVGrid(
      columns: [GridItem(.adaptive(minimum: dynamicTypeSize.isAccessibilitySize ? 140 : 76), spacing: LiveSpace.tight, alignment: .top)],
      spacing: LiveSpace.small
    ) {
      toggle("Audio only", icon: "headphones", isOn: controller.audioOnly) { controller.setAudioOnly(!controller.audioOnly) }
      if let onPictureInPicture {
        toggle("Picture in Picture", icon: "pip.enter", isOn: false, action: onPictureInPicture)
          .accessibilityIdentifier("live.player.pip")
      }
      LivePlayerTile(title: "AirPlay", icon: "airplayvideo", isOn: controller.airPlay.isActive)
        .accessibilityHidden(true)
        .overlay { AirPlayRouteButton(isInvisible: true) }
      LivePlaybackSleepTimerMenu(coordinator: coordinator) {
        LivePlayerTile(title: "Timer", icon: "moon.zzz", isOn: coordinator.sleepTimer.isActive)
      }
      .tint(.primary)
      .accessibilityLabel(Text("Sleep timer"))
      if !controller.isLiveStream {
        toggle("Loop", icon: "repeat", isOn: controller.loopsPlayback) { controller.setLooping(!controller.loopsPlayback) }
      }
      toggle("Muted", icon: "speaker.slash", isOn: controller.muted) { controller.setMuted(!controller.muted) }
      toggle("Cinema mode", icon: "theatermasks", isOn: cinemaMode) { cinemaMode.toggle() }
      if controller.supportsBulletComments {
        toggle("Danmaku", icon: "text.bubble", isOn: controller.bulletCommentsEnabled) {
          controller.setBulletCommentsEnabled(!controller.bulletCommentsEnabled)
        }
      }
    }
  }

  private func toggle(_ title: LocalizedStringKey, icon: String, isOn: Bool, action: @escaping () -> Void) -> some View {
    Button(action: action) { LivePlayerTile(title: title, icon: icon, isOn: isOn) }
      .buttonStyle(LivePressStyle())
      .accessibilityAddTraits(isOn ? [.isToggle, .isSelected] : .isToggle)
  }
}

private struct LivePlayerTile: View {
  let title: LocalizedStringKey
  let icon: String
  let isOn: Bool
  @Environment(\.themePalette) private var palette

  var body: some View {
    VStack(spacing: LiveSpace.tight) {
      Image(systemName: isOn ? filled : icon)
        .font(.system(size: 21, weight: .medium))
        .foregroundStyle(isOn ? palette.background : .primary)
        .frame(maxWidth: .infinity, minHeight: 48)
        .background(
          AnyShapeStyle(.primary.opacity(isOn ? 1 : 0.08)),
          in: RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous)
        )
      Text(title)
        .liveText(.detail)
        .foregroundStyle(.secondary)
        .lineLimit(2)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }
    .contentShape(Rectangle())
    .liveMotion(.quick, value: isOn)
  }

  private var filled: String { ["text.bubble", "speaker.slash", "theatermasks"].contains(icon) ? "\(icon).fill" : icon }
}
