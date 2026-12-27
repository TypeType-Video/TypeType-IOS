import Foundation

// What a chat needs to draw its messages, with the lists of the channel and of everyone still apart.
struct LiveTwitchChatLibrary {
  let channel: LiveTwitchChatAssets
  let global: LiveTwitchChatAssets
  let emotes: [String: LiveTwitchThirdPartyEmote]
  let badges: [String: LiveTwitchChatBadge]

  init(channel: LiveTwitchChatAssets = .empty, global: LiveTwitchChatAssets = .empty) {
    self.channel = channel
    self.global = global
    let merged = channel.merged(over: global)
    emotes = Dictionary(merged.emotes.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })
    badges = merged.badges
  }

  static func load(_ service: LiveTwitchAccountServiceProtocol, login: String) async -> LiveTwitchChatLibrary {
    async let global = try? service.chatAssets(login: nil)
    async let channel = try? service.chatAssets(login: login)
    return LiveTwitchChatLibrary(channel: await channel ?? .empty, global: await global ?? .empty)
  }
}
