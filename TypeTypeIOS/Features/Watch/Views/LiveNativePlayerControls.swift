import SwiftUI

// What is touched all the time lies in the middle, one thing waits in each corner, and the timeline never covers the
// picture on the page: it lives right under it.
struct LiveNativePlayerControls: View {
  @ObservedObject var controller: LivePlayerController
  @ObservedObject var controls: LiveNativeControlsState
  @ObservedObject var scrub: LiveScrub
  var isFullscreen = false
  var sideInset: CGFloat = 0
  let actions: LivePlayerActions
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass

  // A large picture is touched from further away.
  private var isLarge: Bool { isFullscreen || horizontalSizeClass == .regular }

  var body: some View {
    ZStack {
      if showsControls {
        Color.black.opacity(scrub.isActive ? 0 : 0.42).allowsHitTesting(false)
        Group {
          if controller.state != .loading, !(isFullscreen && scrub.showsScenes) {
            LivePlayerTransport(
              controller: controller, playSize: isLarge ? 52 : 40, spacing: isLarge ? 72 : 36
            ) { controls.scheduleHide() }
          }
          corners
        }
        .opacity(scrub.isActive ? 0 : 1)
        if isFullscreen {
          LiveFullscreenBar(
            controller: controller, scrub: scrub, onLiveRewind: actions.liveRewind,
            onHold: { $0 ? controls.keepVisible() : controls.scheduleHide() }
          )
          .padding(.horizontal, sideInset)
          .frame(maxHeight: .infinity, alignment: .bottom)
        }
      } else {
        LivePlayerAirPlayBadge(sendsSoundOnly: controller.nativePlayback != nil)
      }
    }
    .foregroundStyle(.white)
    .liveMotion(.quick, value: showsControls)
    .onChange(of: controller.state) {
      switch controller.state {
      case .playing:
        controls.scheduleHide()
      case .loading where hasStarted:
        if controls.visible { controls.keepVisible() }
      default:
        controls.keepVisible()
      }
    }
  }

  private var showsControls: Bool {
    switch controller.state {
    case .ready, .paused: return true
    case .playing: return controls.visible || isFullscreen && scrub.isActive
    // A seek buffers: the timeline stays so the new position remains readable until playback resumes.
    case .loading: return hasStarted && (controls.visible || isFullscreen && scrub.isActive)
    case .idle, .failed: return false
    }
  }

  private var hasStarted: Bool { controller.hasStartedPlaying }

  private var corners: some View {
    VStack(spacing: 0) {
      HStack(alignment: .top, spacing: LiveSpace.hair) {
        if isFullscreen {
          LiveOverPictureButton(
            icon: "arrow.down.right.and.arrow.up.left", label: "Exit full screen",
            identifier: "live.player.fullscreen-toggle", action: actions.fullscreen
          )
          LiveFullscreenTitle(controller: controller)
        } else {
          LiveOverPictureButton(
            icon: "chevron.down", label: "Minimize player", identifier: "live.player.minimize", action: actions.minimize
          )
        }
        if let login = controller.stream?.twitchMedia?.recordingOwner {
          LivePlayerLiveBadge(behind: true) { actions.goLive(login) }
        }
        Spacer(minLength: LiveSpace.small)
        if controller.isLiveStream, controller.video.isTwitchChannel {
          LiveTwitchDelayPill(controller: controller) { controls.hold($0) }
        }
        if let chat = actions.sideChat {
          LiveOverPictureButton(
            icon: chat.isShown ? "bubble.right.fill" : "bubble.right", label: chat.isShown ? "Hide chat" : "Show chat",
            identifier: "live.player.side-chat"
          ) {
            chat.toggle()
            controls.scheduleHide()
          }
        }
        if !controller.availableSubtitles.isEmpty {
          LiveOverPictureButton(
            icon: controller.subtitlesEnabled ? "captions.bubble.fill" : "captions.bubble",
            label: "Subtitles", identifier: "live.player.subtitles.toggle"
          ) {
            controller.setSubtitlesEnabled(!controller.subtitlesEnabled)
            controls.scheduleHide()
          }
          .accessibilityAddTraits(controller.subtitlesEnabled ? .isSelected : [])
        }
        LiveOverPictureButton(
          icon: "slider.horizontal.3", label: "Player options", identifier: "live.player.options", action: actions.options
        )
      }
      Spacer(minLength: 0)
      if !isFullscreen {
        HStack(spacing: LiveSpace.tight) {
          if controller.isLiveStream, controller.video.isTwitchChannel {
            LivePlayerLiveTrack(
              controller: controller, onHold: { $0 ? controls.keepVisible() : controls.scheduleHide() },
              onRewind: actions.liveRewind
            )
            .liveText(.detail)
            .monospacedDigit()
            .padding(.leading, LiveSpace.tight)
          } else {
            Spacer(minLength: 0)
          }
          LiveOverPictureButton(
            icon: "arrow.up.left.and.arrow.down.right", label: "Full screen",
            identifier: "live.player.fullscreen-toggle", action: actions.fullscreen
          )
        }
      }
    }
    .padding(isFullscreen ? LiveSpace.regular : LiveSpace.hair)
    .padding(.horizontal, isFullscreen ? sideInset : 0)
    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
  }
}

struct LivePlayerActions {
  var fullscreen: () -> Void
  var minimize: () -> Void = {}
  var options: () -> Void
  var sideChat: LivePlayerSideChat?
  var liveRewind: (LiveTwitchArchive, TimeInterval) -> Void = { _, _ in }
  var goLive: (String) -> Void = { _ in }
}

struct LivePlayerSideChat {
  let isShown: Bool
  let toggle: () -> Void
}
