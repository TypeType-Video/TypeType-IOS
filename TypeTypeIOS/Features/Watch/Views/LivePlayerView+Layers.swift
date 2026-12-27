import SwiftUI

extension LivePlayerView {
  @ViewBuilder
  func pictureLayers(width: CGFloat) -> some View {
    videoSurface(width: width)
      .onChange(of: accessibleControls, initial: true) { _, value in
        nativeControls.staysVisible = value
      }
    if let posterURL { LivePosterCover(url: posterURL, controller: controller).allowsHitTesting(false) }
    if controller.drawsOwnControls {
      LiveEndScreenOverlay(controller: controller, onOpen: onOpenLink)
    }
    if controller.audioOnly {
      LiveAudioOnlyPoster(
        posterURL: posterURL,
        title: controller.stream?.title ?? controller.video.title,
        isPlaying: controller.state == .playing,
        showsDetails: showsAudioOnlyDetails,
        showsTitle: showsFullscreenLayout
      )
    }
  }

  @ViewBuilder var messageLayers: some View {
    LiveScrubPreview(controller: controller, scrub: scrub, isFullscreen: showsFullscreenLayout, sideInset: sideInset)
    speedBoostOverlay
    swipeAdjustmentOverlay
    statusOverlay
    LiveDanmakuJumpPrompt(controller: controller).opacity(isQuiet ? 0 : 1)
    if controller.drawnSubtitleTime != nil, !isMini {
      LiveNativeSubtitleOverlay(controller: controller, subtitles: controller.nativeSubtitles, lift: showsFullscreenLayout ? 40 : LiveSpace.small)
    }
  }

  var transport: some View {
    let isFree = coordinator.upcoming == nil
    return LiveNativePlayerControls(
      controller: controller,
      controls: nativeControls,
      scrub: scrub,
      isFullscreen: showsFullscreenLayout,
      sideInset: sideInset,
      actions: LivePlayerActions(
        fullscreen: toggleFullscreen,
        minimize: onMinimize,
        options: { showsOptions = true },
        sideChat: showsFullscreenLayout ? sideChat : nil,
        liveRewind: rewindLive,
        goLive: { coordinator.open(LiveTwitchPlayback.item(for: .channel($0))) }
      )
    )
    // The controls of one size never travel to the places of the other: they leave, and the others come.
    .id(showsFullscreenLayout)
    .transition(.asymmetric(insertion: .opacity.animation(LiveMotion.quick.current.delay(0.3)), removal: .opacity.animation(LiveMotion.quick.current)))
    .opacity(isFree && !isQuiet ? 1 : 0)
    .allowsHitTesting(isFree)
  }

  @ViewBuilder var noticeLayers: some View {
    seekFeedbackOverlay
    // Above the transport controls: below them the UIKit overlay never gets taps.
    LiveSponsorBlockOverlay(controller: controller, fillsAvailableSpace: false)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
      .padding(.top, LiveSpace.tight)
      .opacity(isQuiet || coordinator.upcoming != nil ? 0 : 1)
    LiveNextVideoOverlay(coordinator: coordinator).opacity(isQuiet ? 0 : 1)
    playbackStatusAccessibilityElement
    playbackPositionAccessibilityElement
  }

  // The controls bring their own way down; without them it stays on the picture.
  var showsPageButtons: Bool {
    guard !isQuiet else { return false }
    guard controller.drawsOwnPlayer else { return !showsFullscreenLayout }
    switch controller.state {
    case .idle, .loading: return !controller.hasStartedPlaying || !controller.drawsOwnControls
    case .failed: return true
    case .ready, .playing, .paused: return false
    }
  }

  var pageButtons: some View {
    HStack(spacing: LiveSpace.tight) {
      if showsFullscreenLayout {
        LiveOverPictureButton(
          icon: "arrow.down.right.and.arrow.up.left", label: "Exit full screen",
          identifier: "live.player.fullscreen-toggle", action: toggleFullscreen
        )
      } else {
        LiveOverPictureButton(icon: "chevron.down", label: "Minimize player", identifier: "live.player.minimize", action: onMinimize)
      }
      LivePlayerQualityMenu(controller: controller)
    }
    .padding(LiveSpace.tight)
    .padding(.horizontal, showsFullscreenLayout ? sideInset : 0)
    // The system controls keep their own buttons in both top corners.
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: controller.drawsOwnPlayer ? .topLeading : .top)
  }

  var pictureInPictureAction: (() -> Void)? {
    guard !controller.audioOnly, controller.pictureInPicture.isAvailable else { return nil }
    return { coordinator.enterPictureInPicture() }
  }

  private func toggleFullscreen() {
    // The layout follows the window, not the flag: a landscape window without the flag must still exit.
    if controller.isPresentingFullscreen || showsFullscreenLayout {
      controller.exitNativeFullscreen("player-toggle", byUser: true)
    } else {
      controller.enterNativeFullscreen("player-toggle")
    }
  }
}
