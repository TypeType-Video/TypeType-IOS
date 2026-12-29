import XCTest
@testable import TypeTypeIOS

final class LiveSettingsSearchIndexTests: XCTestCase {
  func testFindsSingleSettingsInsideSubPagesAndRanksTitleMatchesFirst() {
    let entries = LiveSettingsSearchIndex.entries(pages: [.appearance, .player, .content, .privacy])
    let speed = LiveSettingsSearchIndex.search("speed", in: entries)
    XCTAssertTrue(speed.prefix(4).contains { $0.title == "Default speed" })
    XCTAssertTrue(speed.contains { $0.title == "Danmaku speed" && $0.target == .danmaku })
    XCTAssertEqual(LiveSettingsSearchIndex.search("  HISTORY ", in: entries).first?.target, .page(.privacy))
    XCTAssertTrue(LiveSettingsSearchIndex.search("sponsor", in: entries).allSatisfy { $0.target == .sponsorBlock || $0.target == .page(.player) })
    XCTAssertTrue(LiveSettingsSearchIndex.search("", in: entries).isEmpty)
  }

  func testFindsMusicOnHome() {
    let results = LiveSettingsSearchIndex.search("music on the home", in: LiveSettingsSearchIndex.entries(pages: [.content]))
    XCTAssertEqual(results.first?.target, .page(.content))
  }

  func testLeavesOutPagesTheInstanceDoesNotOffer() {
    let entries = LiveSettingsSearchIndex.entries(pages: [.appearance])
    XCTAssertTrue(LiveSettingsSearchIndex.search("speed", in: entries).isEmpty)
  }

  func testLinkedAccountsAreFoundByServiceName() {
    let results = LiveSettingsSearchIndex.search("twitch", in: LiveSettingsSearchIndex.entries(pages: [.player]))
    XCTAssertEqual(results.first?.target, .page(.accounts))
  }

  func testAGuestIsNotOfferedWhatTheServerRefusesThem() {
    let open = LiveSettingsPage.groups.flatMap(\.pages).filter { !$0.needsAccount }
    XCTAssertTrue([.player, .downloads, .content, .blocked, .appearance, .privacy, .about].allSatisfy(open.contains))
    XCTAssertFalse([.data, .rss, .report, .notifications].contains(where: open.contains))
  }
}
