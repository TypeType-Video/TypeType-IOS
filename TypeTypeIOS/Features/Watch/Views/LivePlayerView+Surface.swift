import SwiftUI

extension LivePlayerView {
  func videoSurface(width: CGFloat) -> some View {
    surfaceContent
      .accessibilityIdentifier("live.player.surface")
      .overlay {
        LivePictureInPictureNotice(pictureInPicture: controller.pictureInPicture)
      }
      .onAppear {
        controller.pictureInPicture.markControlsRefresh()
      }
      // Seek and speed gestures on the video surface only: at container level a double tap on pause also seeks.
      // With AVKit's own controls they stay off, or a tap on AVKit's buttons is taken from them.
      .simultaneousGesture(
        SpatialTapGesture(count: 2)
          .onEnded { value in
            nativeControls.cancelTap()
            handleDoubleTap(at: value.location, width: width)
          },
        including: ownTapGestures
      )
      .simultaneousGesture(
        TapGesture()
          .onEnded { scrub.showsScenes ? scrub.showScenes(false) : nativeControls.tap() },
        including: ownTapGestures
      )
      .simultaneousGesture(speedRampGesture, including: ownTapGestures)
      .onChange(of: isSpeedRamping) { _, ramping in
        if !ramping { endSpeedRamp() }
      }
  }

  // One gesture owns the speed ramp: a separate long press and drag let the drag win before the hold.
  // `.first(true)` arrives on touch down, before the hold: starting there left every plain tap stuck at 2x, since a
  // failed long press never reaches onEnded. The GestureState resets on end, failure and cancel alike.
  private var speedRampGesture: some Gesture {
    LongPressGesture(minimumDuration: PlayerFullscreenExitRules.speedRampHold)
      .sequenced(before: DragGesture(minimumDistance: 0))
      .updating($isSpeedRamping) { value, ramping, _ in
        if case .second(true, _) = value { ramping = true }
      }
      .onChanged { value in
        guard case let .second(true, drag) = value else { return }
        beginSpeedRamp()
        if let drag {
          applySpeedRamp(translationHeight: drag.translation.height)
        }
      }
      .onEnded { _ in
        endSpeedRamp()
      }
  }

  func rewindLive(_ archive: LiveTwitchArchive, to position: TimeInterval) {
    Task { [controller, coordinator] in
      coordinator.open(await controller.prepareTwitchRewind(archive, to: position))
    }
  }

  // On the page a vertical swipe moves the player; the levels wait for full screen, where nothing moves.
  private var swipeAdjustmentAction: ((PlayerSwipeAdjustmentEvent) -> Void)? {
    showsFullscreenLayout ? { handleSwipeAdjustment($0) } : nil
  }

  private var ownTapGestures: GestureMask {
    controller.drawsOwnControls ? .all : .subviews
  }

  @ViewBuilder
  private var surfaceContent: some View {
    if let playback = controller.nativePlayback {
      LiveNativeVideoView(
        playback: playback,
        controller: controller,
        onSwipeAdjustment: swipeAdjustmentAction,
        onHorizontalSeek: { handleHorizontalSeek($0) }
      )
    } else {
      LivePlayerLayerView(
        player: controller.player,
        controller: controller,
        onSwipeAdjustment: swipeAdjustmentAction,
        onHorizontalSeek: { handleHorizontalSeek($0) },
        onPictureInPictureUIRestore: { completion in
          PictureInPictureRestore.restore(
            canRestore: coordinator.hasActivePlayback,
            prepare: { coordinator.expand() },
            isPrepared: { coordinator.presentation == .expanded },
            completion: completion
          )
        },
        showsSystemControls: !controller.drawsOwnControls && !isMini && !controller.isOnTV
      )
    }
  }
}
