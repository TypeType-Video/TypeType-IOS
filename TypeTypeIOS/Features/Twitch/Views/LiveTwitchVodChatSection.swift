import SwiftUI

struct LiveTwitchVodChatSection: View {
  @ObservedObject var controller: LivePlayerController
  @StateObject private var model: LiveTwitchVodChatViewModel
  let onOpenURL: (URL) -> Void
  @State private var pendingURL: URL?

  init(controller: LivePlayerController, model: @autoclosure @escaping () -> LiveTwitchVodChatViewModel, onOpenURL: @escaping (URL) -> Void) {
    self.controller = controller
    _model = StateObject(wrappedValue: model())
    self.onOpenURL = onOpenURL
  }

  var body: some View {
    let comments = model.window.visibleComments(at: controller.position)
    LiveChatScroll(
      messages: comments,
      empty: Text(model.unavailable ? "The chat replay of this video is not available." : "No messages at this point of the video.")
    ) { comment in
      LiveTwitchChatMessageRow(
        author: comment.author,
        login: comment.login ?? comment.author,
        color: comment.color,
        badges: (comment.badges ?? []).compactMap { model.badges[$0] },
        parts: LiveTwitchChatParts.parts(text: comment.text, native: comment.emotes ?? [], emotes: model.emotes),
        onOpenURL: { pendingURL = $0 }
      )
    }
    .frame(maxHeight: .infinity)
    .task { await model.loadAssets() }
    .task(id: Int(controller.position)) { await model.follow(position: controller.position) }
    .liveTwitchExternalLinkConfirmation($pendingURL, onOpen: onOpenURL)
    .accessibilityIdentifier("live.twitch.chat-replay")
  }
}
