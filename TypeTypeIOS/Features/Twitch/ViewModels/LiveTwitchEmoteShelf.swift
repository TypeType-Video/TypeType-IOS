import Foundation

// Kept apart from the chat: the grid would be drawn again at every message.
@MainActor
final class LiveTwitchEmoteShelf: ObservableObject {
  struct Section: Identifiable, Equatable {
    enum Title: Hashable { case none, recent, channel }

    let title: Title
    let emotes: [LiveTwitchEmoteImage]
    var id: Title { title }
  }

  @Published private(set) var catalogue = LiveTwitchEmoteCatalogue()
  @Published private(set) var recent: [LiveTwitchEmoteImage] = []
  private var assets = LiveTwitchChatLibrary()
  private var own: LiveTwitchUserEmotes?
  private var opened: [String] = []
  private let store: LiveTwitchRecentEmotes

  init(store: LiveTwitchRecentEmotes = LiveTwitchRecentEmotes(defaults: .standard)) {
    self.store = store
  }

  var tabs: [LiveTwitchEmoteTab] {
    LiveTwitchEmoteTab.allCases.filter { $0 == .recent ? !recent.isEmpty : catalogue.lists[$0] != nil }
  }

  func sections(of tab: LiveTwitchEmoteTab) -> [Section] {
    guard tab == .recent else { return [Section(title: .none, emotes: catalogue.lists[tab] ?? [])] }
    let channel = catalogue.lists[.channel] ?? []
    return [Section(title: .recent, emotes: recent)] + (channel.isEmpty ? [] : [Section(title: .channel, emotes: channel)])
  }

  // The order is read once per opening: an emote that jumped to the front would slip away from under the finger.
  func open() {
    opened = store.names
    refreshRecent()
  }

  func use(_ emote: LiveTwitchEmoteImage) {
    store.add(emote.name)
  }

  func fill(_ library: LiveTwitchChatLibrary) {
    assets = library
    rebuild()
  }

  func fill(own emotes: LiveTwitchUserEmotes) {
    own = emotes
    rebuild()
  }

  private func rebuild() {
    catalogue = LiveTwitchEmoteCatalogue(channel: assets.channel, global: assets.global, own: own)
    refreshRecent()
  }

  private func refreshRecent() {
    recent = opened.compactMap { catalogue[$0] }
  }
}
