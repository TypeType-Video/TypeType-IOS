import SwiftUI

struct LiveTwitchChatSection: View {
  @StateObject private var model: LiveTwitchChatViewModel
  let onOpenURL: (URL) -> Void
  let onLink: () -> Void
  @State private var pendingURL: URL?
  @State private var showsEmotes = false

  init(model: @autoclosure @escaping () -> LiveTwitchChatViewModel, onOpenURL: @escaping (URL) -> Void, onLink: @escaping () -> Void) {
    _model = StateObject(wrappedValue: model())
    self.onOpenURL = onOpenURL
    self.onLink = onLink
  }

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
      .padding(.horizontal, LiveSpace.regular)
      messages
      VStack(alignment: .leading, spacing: LiveSpace.tight) {
        if let notice = model.notice {
          Text(verbatim: notice).liveText(.detail).foregroundStyle(.secondary)
        }
        composer
      }
      .padding(.horizontal, LiveSpace.regular)
      .padding(.vertical, LiveSpace.tight)
    }
    .task { await model.run() }
    .sheet(isPresented: $showsEmotes) {
      LiveTwitchEmotePicker(model: model) { showsEmotes = false }
    }
    .liveTwitchExternalLinkConfirmation($pendingURL, onOpen: onOpenURL)
    .accessibilityIdentifier("live.twitch.chat")
  }

  private var messages: some View {
    LiveChatScroll(
      messages: model.chat.messages,
      empty: Text(model.status == .live ? "No messages yet. Say hi!" : "Connecting to the chat…")
    ) { row($0) }
    .frame(maxHeight: .infinity)
  }

  @ViewBuilder
  private func row(_ event: LiveTwitchChatEvent) -> some View {
    if event.kind == .message, let text = event.text {
      LiveTwitchChatMessageRow(
        author: event.author,
        login: event.login ?? event.author,
        color: event.color,
        badges: event.badges.compactMap { model.badges[$0] },
        parts: LiveTwitchChatParts.parts(text: text, native: event.emotes, emotes: model.emotes, selfLogin: model.account?.login ?? ""),
        deleted: event.deleted,
        isAction: event.action,
        onOpenURL: { pendingURL = $0 }
      )
    } else if let text = event.system ?? event.text {
      Text(verbatim: text).liveText(.detail).foregroundStyle(.secondary)
    }
  }

  @ViewBuilder
  private var composer: some View {
    if model.canWrite {
      HStack(spacing: LiveSpace.small) {
        Button { showsEmotes = true } label: { Image(systemName: "face.smiling").font(.title3) }
          .tint(.primary)
          .accessibilityLabel(Text("Emotes"))
        TextField("Send a message", text: $model.draft)
          .submitLabel(.send)
          .onSubmit { Task { await model.send() } }
          .padding(.horizontal, LiveSpace.small)
          .padding(.vertical, LiveSpace.tight)
          .background(.primary.opacity(0.09), in: Capsule())
        Button { Task { await model.send() } } label: { Image(systemName: "arrow.up.circle.fill").font(.title2) }
          .disabled(model.isSending || model.draft.trimmingCharacters(in: .whitespaces).isEmpty)
          .accessibilityLabel(Text("Send"))
      }
    } else {
      Button(action: onLink) {
        Label("Link a Twitch account to chat.", systemImage: "person.crop.circle.badge.plus")
          .liveText(.strong)
          .frame(maxWidth: .infinity)
          .padding(.vertical, LiveSpace.small)
          .background(.primary.opacity(0.09), in: Capsule())
      }
      .buttonStyle(.plain)
    }
  }
}

struct LiveTwitchEmotePicker: View {
  @ObservedObject var model: LiveTwitchChatViewModel
  let onDone: () -> Void
  @State private var query = ""

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: LiveSpace.regular) {
          section("Twitch", model.userEmotes.filter(matches).map { LiveTwitchChatParts.twitchEmote(id: $0.id, name: $0.name) })
          section("Channel", model.emotes.values.filter { matches($0.name) }.sorted { $0.name < $1.name }
            .map { LiveTwitchEmoteImage(name: $0.name, url: URL(string: $0.url2x ?? $0.url)) })
        }
        .padding()
      }
      .searchable(text: $query, prompt: Text("Search an emote"))
      .navigationTitle("Emotes")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done", action: onDone) } }
      .task { await model.loadUserEmotes() }
    }
    .presentationDetents([.medium, .large])
  }

  private func matches(_ emote: LiveTwitchUserEmote) -> Bool { matches(emote.name) }

  private func matches(_ name: String) -> Bool {
    query.isEmpty || name.localizedCaseInsensitiveContains(query)
  }

  @ViewBuilder
  private func section(_ title: LocalizedStringKey, _ emotes: [LiveTwitchEmoteImage]) -> some View {
    if !emotes.isEmpty {
      Text(title).liveText(.title)
      LazyVGrid(columns: [GridItem(.adaptive(minimum: LiveTarget.minimum), spacing: LiveSpace.tight)], spacing: LiveSpace.tight) {
        ForEach(emotes, id: \.name) { emote in
          Button { model.insert(emote.name) } label: {
            LiveRemoteImage(url: emote.url, contentMode: .fit).frame(width: 36, height: 36)
              .frame(minWidth: LiveTarget.minimum, minHeight: LiveTarget.minimum)
          }
          .buttonStyle(.plain)
          .accessibilityLabel(Text(verbatim: emote.name))
        }
      }
    }
  }
}
