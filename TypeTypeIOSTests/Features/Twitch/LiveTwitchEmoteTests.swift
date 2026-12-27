import XCTest
@testable import TypeTypeIOS

final class LiveTwitchEmoteCatalogueTests: XCTestCase {
  func testEveryListHoldsItsOwnEmotesAndAnEmptyOneIsMissing() {
    let catalogue = LiveTwitchEmoteCatalogue(
      channel: assets([("zoom", "7tv"), ("Alpha", "bttv")]), global: assets([("beta", "7tv"), ("Alpha", "7tv")]), own: nil
    )
    XCTAssertEqual(catalogue.lists[.channel]?.map(\.name), ["Alpha", "zoom"])
    XCTAssertEqual(catalogue.lists[.sevenTV]?.map(\.name), ["beta", "zoom"])
    XCTAssertEqual(catalogue.lists[.betterTTV]?.map(\.name), ["Alpha"])
    XCTAssertNil(catalogue.lists[.frankerFaceZ])
    XCTAssertNil(catalogue.lists[.twitch])
  }

  func testTheSubscriberEmotesOfTheChannelLeadItsList() {
    let own = LiveTwitchUserEmotes(channelID: "7", emotes: [
      LiveTwitchUserEmote(id: "1", name: "Kappa", type: "GLOBALS", ownerID: nil),
      LiveTwitchUserEmote(id: "2", name: "zedHi", type: "SUBSCRIPTIONS", ownerID: "7"),
      LiveTwitchUserEmote(id: "3", name: "otherHi", type: "SUBSCRIPTIONS", ownerID: "8"),
      LiveTwitchUserEmote(id: "4", name: "\\:-?\\)", type: "SMILIES", ownerID: nil),
    ])
    let catalogue = LiveTwitchEmoteCatalogue(channel: assets([("alpha", "7tv")]), global: .empty, own: own)
    XCTAssertEqual(catalogue.lists[.channel]?.map(\.name), ["zedHi", "alpha"])
    XCTAssertEqual(catalogue.lists[.twitch]?.map(\.name), ["Kappa", "otherHi", "zedHi"])
  }

  func testASearchPutsTheNamesThatStartWithItFirst() {
    let catalogue = LiveTwitchEmoteCatalogue(
      channel: assets([("aPepe", "7tv"), ("PepeHands", "7tv"), ("Sadge", "7tv")]), global: .empty, own: nil
    )
    XCTAssertEqual(catalogue.search(" pepe").map(\.name), ["PepeHands", "aPepe"])
    XCTAssertEqual(catalogue.search("  "), [])
  }
}

@MainActor
final class LiveTwitchEmoteShelfTests: XCTestCase {
  func testTheRecentEmotesComeBackInOrderWhereTheChannelHasThem() throws {
    let store = try store()
    let shelf = LiveTwitchEmoteShelf(store: store)
    shelf.fill(LiveTwitchChatLibrary(channel: assets([("one", "7tv"), ("two", "7tv")])))
    shelf.open()
    XCTAssertEqual(shelf.tabs, [.channel, .sevenTV])
    for name in ["one", "elsewhere", "two"] { shelf.use(LiveTwitchEmoteImage(name: name, url: nil)) }
    XCTAssertEqual(shelf.recent, [], "The grid must not move while it is open")
    shelf.open()
    XCTAssertEqual(shelf.recent.map(\.name), ["two", "one"])
    XCTAssertEqual(shelf.tabs, [.recent, .channel, .sevenTV])
    XCTAssertEqual(shelf.sections(of: .recent).map(\.title), [.recent, .channel])
  }

  func testTheRecentEmotesStayFewAndNeverRepeat() throws {
    let store = try store()
    for index in 0..<60 { store.add("emote\(index)") }
    store.add("emote30")
    XCTAssertEqual(store.names.count, LiveTwitchRecentEmotes.maximum)
    XCTAssertEqual(store.names.first, "emote30")
    XCTAssertEqual(Set(store.names).count, store.names.count)
  }

  private func store() throws -> LiveTwitchRecentEmotes {
    let suite = "LiveTwitchEmoteShelfTests"
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    defaults.removePersistentDomain(forName: suite)
    return LiveTwitchRecentEmotes(defaults: defaults)
  }
}

private func assets(_ emotes: [(name: String, provider: String)]) -> LiveTwitchChatAssets {
  LiveTwitchChatAssets(channelID: nil, badges: [:], emotes: emotes.map {
    LiveTwitchThirdPartyEmote(
      name: $0.name, url: "https://example.com/\($0.name)", url2x: nil, provider: $0.provider, animated: nil, zeroWidth: nil
    )
  })
}
