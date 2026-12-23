import SwiftUI

struct LiveChatSectionView: View {
  @StateObject private var feed: LiveChatFeed

  init(videoURL: String, service: LiveChatService?) {
    _feed = StateObject(wrappedValue: LiveChatFeed(videoURL: videoURL, service: service))
  }

  var body: some View {
    VStack(alignment: .leading, spacing: LiveSpace.small) {
      HStack {
        Text("Live chat").livePageSectionTitle()
        Spacer()
        if !isRunning { Text(statusText).liveText(.detail).foregroundStyle(.secondary) }
      }
      LiveChatScroll(messages: feed.buffer.messages, empty: Text(statusText)) { messageRow($0) }
        .frame(height: 320)
        .background(.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: LiveRadius.card, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: LiveRadius.card, style: .continuous))
    }
    .onAppear { feed.start() }
    .onDisappear { feed.stop() }
    .accessibilityIdentifier("live.chat.section")
  }

  private func messageRow(_ message: LiveChatMessage) -> some View {
    (Text(verbatim: message.author + "  ")
      .font(LiveTextStyle.strong.font)
      .foregroundColor(message.moderator ? .blue : .secondary)
      + Text(verbatim: message.text).font(LiveTextStyle.text.font))
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityElement(children: .combine)
  }

  private var isRunning: Bool { feed.buffer.status == .connected && !feed.buffer.messages.isEmpty }

  private var statusText: LocalizedStringKey {
    switch feed.buffer.status {
    case .connecting: "Connecting"
    case .connected: feed.buffer.messages.isEmpty ? "Waiting for messages" : "Live"
    case .ended: "The live has ended"
    case .unavailable: "No chat for this live"
    }
  }
}
