import SwiftUI

struct LiveTwitchVodChatSection: View {
  @ObservedObject var controller: LivePlayerController
  @ObservedObject var model: LiveTwitchVodChatViewModel
  let onOpenURL: (URL) -> Void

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
        badges: (comment.badges ?? []).compactMap { model.library.badges[$0] },
        parts: LiveTwitchChatParts.parts(text: comment.text, native: comment.emotes ?? [], emotes: model.library.emotes),
        onOpenURL: onOpenURL
      )
    }
    .modifier(LiveTwitchChatFade())
    .frame(maxHeight: .infinity)
    .task(id: Int(controller.position)) { await model.follow(position: controller.position) }
    .accessibilityIdentifier("live.twitch.chat-replay")
  }
}
