import SwiftUI

struct LivePlayerView: View {
  @ObservedObject var controller: LivePlayerController
  @ObservedObject var coordinator: LivePlaybackCoordinator
  @ObservedObject var scrub: LiveScrub
  let light: LiveWatchLight
  let dependencies: AppDependencies
  @EnvironmentObject var preferences: LiveAppPreferencesStore
  let posterURL: URL?
  @Binding var cinemaMode: Bool
  // Docked in the bar: the picture alone, its controls belong to the bar.
  var isMini = false
  // Room taken at each end by the camera when the picture fills the screen.
  var sideInset: CGFloat = 0
  // On its way between two sizes: nothing over the picture.
  var isQuiet = false
  var sideChat: LivePlayerSideChat?
  var onMinimize: () -> Void = {}
  @State var showsOptions = false

  @State var seekFeedback: PlayerDoubleTapSeekFeedback?
  @State var doubleTapSeek: (target: TimeInterval, seconds: Int, direction: PlayerDoubleTapSeekDirection, at: Date)?
  @State var swipeAdjustment: PlayerSwipeAdjustmentState?
  @State var volumeButtonLevel: PlayerSwipeAdjustmentState?
  @State var speedBoostRate: Float?
  @State var systemBrightnessBeforeSwipe: CGFloat?
  @State var longPressBaseRate: Float?
  @GestureState var isSpeedRamping = false
  @StateObject var systemVolume = LiveSystemVolume()
  @StateObject var nativeControls = LiveNativeControlsState()
  @Environment(\.verticalSizeClass) var verticalSizeClass
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  @Environment(\.accessibilityVoiceOverEnabled) var voiceOverEnabled
  var onOpenLink: (URL) -> Void = { _ in }

  var accessibleControls: Bool {
    preferences.preferences.usesAccessiblePlayerControls(voiceOver: voiceOverEnabled)
  }

  var body: some View {
    GeometryReader { proxy in
      ZStack {
        LiveSystemVolumeView(volume: systemVolume)
          .frame(width: 1, height: 1)
          .allowsHitTesting(false)
          .accessibilityHidden(true)
        Color.black
        if controller.leavesSidesEmpty, !showsFullscreenLayout { LiveSideLight(light: light).transition(.opacity) }
        pictureLayers(width: proxy.size.width)
        if let handoff = controller.tvHandoff {
          noticeLayers
          LiveTVHandoffOverlay(
            handoff: handoff, isMini: isMini, isFullscreen: showsFullscreenLayout, sideInset: sideInset,
            timelineIcon: showsFullscreenLayout ? LiveSeekbarIcon(settings: controller.settings) : nil,
            onLeave: showsFullscreenLayout ? toggleFullscreen : onMinimize
          )
        } else {
          messageLayers
          if controller.drawsOwnControls { transport }
          if showsPageButtons { pageButtons }
          noticeLayers
        }
      }
    }
    .liveTouchCloses(showsOptions) { showsOptions = false }
    .liveMotion(.quick, value: isQuiet)
    .onAppear {
      controller.fullscreen.isPageActive = followsDeviceRotation
    }
    .onChange(of: followsDeviceRotation) { _, follows in
      controller.fullscreen.isPageActive = follows
    }
    .onDisappear {
      restoreSystemBrightness()
      controller.fullscreen.isPageActive = false
    }
    .modifier(LiveSponsorBlockUnavailableNotice(controller: controller))
    // A sheet under the picture when the phone is upright, a card by the button when the picture fills the screen.
    .popover(isPresented: $showsOptions, attachmentAnchor: .point(UnitPoint(x: 0.95, y: 0.14)), arrowEdge: .top) { options }
    .onChange(of: showsOptions) { _, shown in nativeControls.hold(shown) }
    .onChange(of: scrub.showsScenes) { _, shown in nativeControls.hold(shown && showsFullscreenLayout) }
    .onChange(of: showsFullscreenLayout) { scrub.showScenes(false) }
  }

  private var options: some View {
    LivePlayerOptionsSheet(
      controller: controller, coordinator: coordinator, dependencies: dependencies, cinemaMode: $cinemaMode,
      onPictureInPicture: pictureInPictureAction
    )
    .frame(minWidth: isPad ? 400 : 340, minHeight: isPad ? 730 : 320)
    .presentationCompactAdaptation(horizontal: .sheet, vertical: .popover)
    // A card given this no longer closes when the page around it is touched.
    .presentationBackgroundInteraction(isSheet ? .enabled(upThrough: .medium) : .automatic)
  }

  // A card takes its smallest size, and on an iPad everything has to be in sight.
  private var isPad: Bool { horizontalSizeClass == .regular && verticalSizeClass == .regular }
  private var isSheet: Bool { horizontalSizeClass == .compact && verticalSizeClass == .regular }

  var showsFullscreenLayout: Bool {
    controller.showsFullscreenLayout(verticalSizeClass: verticalSizeClass)
  }

  private var followsDeviceRotation: Bool {
    coordinator.presentation == .expanded && controller.drawsOwnPlayer
  }
}
