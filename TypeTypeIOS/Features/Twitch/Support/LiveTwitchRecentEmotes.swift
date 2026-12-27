import Foundation

// Names only: the picture comes from the channel being watched, where the same name can be another emote.
struct LiveTwitchRecentEmotes {
  static let maximum = 40
  static let storageKey = "typetype.twitch.recent-emotes"

  let defaults: UserDefaults

  var names: [String] { defaults.stringArray(forKey: Self.storageKey) ?? [] }

  func add(_ name: String) {
    defaults.set(Array(([name] + names.filter { $0 != name }).prefix(Self.maximum)), forKey: Self.storageKey)
  }
}
