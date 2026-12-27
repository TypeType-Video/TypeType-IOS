import Foundation

enum LiveTwitchEmoteTab: String, CaseIterable, Hashable {
  case recent, channel, twitch, sevenTV, betterTTV, frankerFaceZ

  static func provider(_ name: String?) -> LiveTwitchEmoteTab? {
    switch name?.lowercased() {
    case "7tv": .sevenTV
    case "bttv": .betterTTV
    case "ffz": .frankerFaceZ
    default: nil
    }
  }
}

// Sorted once when the lists arrive: a channel can bring eight hundred emotes, and the grid is drawn again at every touch.
struct LiveTwitchEmoteCatalogue: Equatable {
  private(set) var lists: [LiveTwitchEmoteTab: [LiveTwitchEmoteImage]] = [:]
  private(set) var all: [LiveTwitchEmoteImage] = []
  private var named: [String: LiveTwitchEmoteImage] = [:]

  init() {}

  init(channel: LiveTwitchChatAssets, global: LiveTwitchChatAssets, own: LiveTwitchUserEmotes?) {
    // Twitch names its smileys by a pattern that matches them, which nobody writes.
    let twitch = (own?.emotes ?? []).filter { $0.type != "SMILIES" }.map { (LiveTwitchChatParts.twitchEmote(id: $0.id, name: $0.name), $0.ownerID) }
    let merged = channel.merged(over: global).emotes
    let ofChannel = twitch.filter { $0.1 != nil && $0.1 == own?.channelID }.map(\.0)
    lists[.channel] = ofChannel + Self.sorted(channel.emotes.map(\.image))
    lists[.twitch] = Self.sorted(twitch.map(\.0))
    for (tab, emotes) in Dictionary(grouping: merged, by: { LiveTwitchEmoteTab.provider($0.provider) }) {
      if let tab { lists[tab] = Self.sorted(emotes.map(\.image)) }
    }
    lists = lists.mapValues(Self.unique).filter { !$0.value.isEmpty }
    all = Self.unique(Self.sorted(merged.map(\.image) + twitch.map(\.0)))
    named = Dictionary(all.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })
  }

  subscript(name: String) -> LiveTwitchEmoteImage? { named[name] }

  // Names that start with the words come first.
  func search(_ words: String) -> [LiveTwitchEmoteImage] {
    let words = words.trimmingCharacters(in: .whitespaces).lowercased()
    guard !words.isEmpty else { return [] }
    let found = all.filter { $0.name.lowercased().contains(words) }
    return found.filter { $0.name.lowercased().hasPrefix(words) } + found.filter { !$0.name.lowercased().hasPrefix(words) }
  }

  private static func sorted(_ emotes: [LiveTwitchEmoteImage]) -> [LiveTwitchEmoteImage] {
    emotes.sorted { $0.name.caseInsensitiveCompare($1.name) == .orderedAscending }
  }

  private static func unique(_ emotes: [LiveTwitchEmoteImage]) -> [LiveTwitchEmoteImage] {
    var names: Set<String> = []
    return emotes.filter { names.insert($0.name).inserted }
  }
}

extension LiveTwitchThirdPartyEmote {
  var image: LiveTwitchEmoteImage { LiveTwitchEmoteImage(name: name, url: URL(string: url2x ?? url)) }
}
