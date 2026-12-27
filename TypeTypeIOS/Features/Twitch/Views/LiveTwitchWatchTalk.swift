import SwiftUI

struct LiveTwitchWatchTalk: View {
  @ObservedObject var chat: LiveTwitchWatchChat
  let controller: LivePlayerController
  let isAway: Bool
  let onOpenURL: (URL) -> Void

  var body: some View {
    switch chat.talk {
    case let .live(model):
      LiveTwitchChatSection(model: model, isAway: isAway, onOpenURL: onOpenURL) { chat.linksAccount = true }
    case let .replay(model):
      LiveTwitchVodChatSection(controller: controller, model: model, onOpenURL: onOpenURL)
    case nil:
      Color.clear
    }
  }
}

// The chat beside a picture that fills the screen. The room is dark there, whatever the theme of the pages.
struct LiveTwitchSideChat: LiveStagePart {
  static let storageKey = "typetype.twitch.side-chat"

  var pose: LiveStagePose
  let geometry: LiveStageGeometry
  let palette: ThemePalette

  static func width(in size: CGSize) -> CGFloat {
    size.width > size.height ? min(max(size.width * 0.33, 250), 360) : 0
  }

  func body(content: Content) -> some View {
    content
      .padding(.bottom, geometry.bottom)
      .padding(.top, max(geometry.top, LiveSpace.regular))
      .padding(.trailing, geometry.cameraLeads ? 0 : geometry.side)
      .frame(width: geometry.sideChat, height: geometry.size.height)
      .environment(\.colorScheme, .dark)
      .environment(\.liveTwitchChatIsBesidePicture, true)
      .environment(\.themePalette, palette)
      .foregroundStyle(.white)
      .opacity(Double(pose.lights.ramp(from: 0.6, to: 1) * (1 - pose.pull.unit)))
      .offset(x: geometry.size.width - geometry.sideChat)
  }
}

private struct LiveTwitchChatIsBesidePictureKey: EnvironmentKey {
  static let defaultValue = false
}

extension EnvironmentValues {
  var liveTwitchChatIsBesidePicture: Bool {
    get { self[LiveTwitchChatIsBesidePictureKey.self] }
    set { self[LiveTwitchChatIsBesidePictureKey.self] = newValue }
  }
}
