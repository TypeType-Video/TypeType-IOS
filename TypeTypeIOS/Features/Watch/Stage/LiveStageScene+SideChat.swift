import SwiftUI

extension LiveStageScene {
  // Room for the chat of Twitch beside a picture that fills the screen, when the viewer keeps it there.
  func sideChat(isFullscreen: Bool) -> CGFloat {
    guard isFullscreen, showsSideChat, offersSideChat else { return 0 }
    return LiveTwitchSideChat.width(in: frame.size) + (frame.cameraLeads ? 0 : frame.side)
  }

  var offersSideChat: Bool {
    LiveTwitchSideChat.width(in: frame.size) > 0
      && LiveTwitchWatchChat.isOffered(for: video, isLive: controller.stream?.isLive == true, dependencies: dependencies)
  }

  var sideChatToggle: LivePlayerSideChat? {
    guard offersSideChat else { return nil }
    return LivePlayerSideChat(isShown: showsSideChat) { showsSideChat.toggle() }
  }

  @ViewBuilder func sideChat(in geometry: LiveStageGeometry) -> some View {
    if geometry.sideChat > 0 {
      LiveTwitchWatchTalk(
        chat: twitchChat, controller: controller, isAway: coordinator.presentation == .mini,
        onOpenURL: { dependencies.linkRouter.open($0) }
      )
      .liveStage(stage) { [palette = ThemePalette(preferences: dependencies.appPreferences.preferences, isDark: true)] in
        LiveTwitchSideChat(pose: $0, geometry: geometry, palette: palette)
      }
      .transition(.opacity)
    }
  }
}
