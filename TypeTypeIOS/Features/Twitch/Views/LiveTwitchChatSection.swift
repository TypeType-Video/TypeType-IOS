import SwiftUI

struct LiveTwitchChatSection: View {
  @ObservedObject var model: LiveTwitchChatViewModel
  let isAway: Bool
  let onOpenURL: (URL) -> Void
  let onLink: () -> Void
  @State private var emotesTop: CGFloat?

  var body: some View {
    VStack(spacing: 0) {
      VStack(alignment: .leading, spacing: LiveSpace.tight) {
        if model.status != .live {
          Label(model.status == .reconnecting ? "Reconnecting to the chat…" : "Connecting to the chat…", systemImage: "arrow.triangle.2.circlepath")
            .liveText(.detail).foregroundStyle(.secondary)
        }
        if let pinned = model.visiblePinned {
          LiveTwitchPinnedCard(pinned: pinned) { model.hide(pinned.id) }
        }
        if let poll = model.visiblePoll {
          LiveTwitchPollCard(poll: poll, canVote: model.canWrite, voted: model.votedPollID == poll.id,
                             onVote: { choice in Task { await model.vote(choice) } }, onHide: { model.hide(poll.id) })
        }
        if let room = model.chat.room { LiveTwitchChatModes(room: room) }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.horizontal, LiveSpace.regular)
      messages
      VStack(alignment: .leading, spacing: LiveSpace.tight) {
        if let notice = model.notice {
          Text(verbatim: notice).liveText(.detail).foregroundStyle(.secondary)
        }
        LiveTwitchChatComposer(model: model, isAway: isAway, coverTop: $emotesTop, onLink: onLink)
      }
      .padding(.horizontal, LiveSpace.regular)
      .padding(.vertical, LiveSpace.tight)
    }
    .modifier(LiveTwitchChatLift(coverTop: emotesTop))
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("live.twitch.chat")
  }

  private var messages: some View {
    LiveChatScroll(
      messages: model.chat.messages,
      empty: Text(model.status == .live ? "No messages yet. Say hi!" : "Connecting to the chat…")
    ) { row($0) }
    .modifier(LiveTwitchChatFade())
    .frame(maxHeight: .infinity)
  }

  @ViewBuilder
  private func row(_ event: LiveTwitchChatEvent) -> some View {
    if event.kind == .message, let text = event.text {
      LiveTwitchChatMessageRow(
        author: event.author,
        login: event.login ?? event.author,
        color: event.color,
        badges: event.badges.compactMap { model.library.badges[$0] },
        parts: LiveTwitchChatParts.parts(text: text, native: event.emotes, emotes: model.library.emotes, selfLogin: model.account?.login ?? ""),
        deleted: event.deleted,
        isAction: event.action,
        onOpenURL: onOpenURL
      )
    } else if let text = event.system ?? event.text {
      Text(verbatim: text).liveText(.detail).foregroundStyle(.secondary)
    }
  }
}

// Old messages fade out under the line of the channel instead of being cut.
struct LiveTwitchChatFade: ViewModifier {
  func body(content: Content) -> some View {
    content.mask {
      VStack(spacing: 0) {
        LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: LiveSpace.wide)
        Rectangle()
      }
    }
  }
}
