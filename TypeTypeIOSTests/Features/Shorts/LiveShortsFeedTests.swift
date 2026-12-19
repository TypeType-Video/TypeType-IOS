import XCTest
@testable import TypeTypeIOS

@MainActor
final class LiveShortsFeedTests: XCTestCase {
  func testChannelsAlternateAndRepeatsAreLeftOut() {
    let page = [short("a1", "a"), short("a2", "a"), short("b1", "b"), short("a1", "a"), short("long", "c", duration: 600)]
    let shorts = LiveShortsFeed.arranged(page, after: [short("a2", "a")])
    XCTAssertEqual(shorts.map(\.id), ["a1", "b1"])
    XCTAssertEqual(LiveShortsFeed.arranged(page, after: []).map(\.id), ["a1", "b1", "a2"])
  }

  func testTheNextPageComesBeforeTheEndAndKeepsWhatIsShown() async {
    var asked: [LiveShortsFeed.Cursor?] = []
    let first = (1...6).map { short("a\($0)", "a") }
    let feed = LiveShortsFeed(settingsService: SettingsStub()) { cursor in
      asked.append(cursor)
      return cursor == nil
        ? .init(shorts: first, next: .recommendations("two"))
        : .init(shorts: [self.short("b1", "b")], next: nil)
    }
    await feed.reload()
    await feed.loadMoreIfNeeded(after: first[0])
    XCTAssertEqual(asked, [nil])
    await feed.loadMoreIfNeeded(after: first[4])
    XCTAssertEqual(asked, [nil, .recommendations("two")])
    XCTAssertEqual(feed.shorts.map(\.id), first.map(\.id) + ["b1"])
    await feed.loadMoreIfNeeded(after: first[5])
    XCTAssertEqual(asked.count, 2)
  }

  func testHiddenShortsAreNeverAskedFor() async {
    var settings = LiveSettings()
    settings.hideShorts = true
    var asked = 0
    let feed = LiveShortsFeed(settingsService: SettingsStub(settings)) { _ in
      asked += 1
      return .init(shorts: [], next: nil)
    }
    await feed.reload()
    XCTAssertEqual(asked, 0)
    XCTAssertTrue(feed.shorts.isEmpty)
  }

  private nonisolated func short(_ id: String, _ channel: String, duration: Int64 = 40) -> LiveVideoItem {
    LiveVideoItem(
      id: id, title: id, url: "https://www.youtube.com/watch?v=\(id)", thumbnailURL: "", uploaderName: channel,
      uploaderURL: "https://www.youtube.com/channel/\(channel)", uploaderAvatarURL: "", duration: duration, viewCount: 0,
      uploadDate: "", uploaded: 0, streamType: "video_stream", isShortFormContent: false, uploaderVerified: false,
      isLive: false, isPostLive: false, isLiveContent: false, requiresMembership: false
    )
  }
}

private struct SettingsStub: LiveSettingsServiceProtocol {
  var value: LiveSettings

  init(_ value: LiveSettings = LiveSettings()) {
    self.value = value
  }

  func settings() async throws -> LiveSettings { value }
  func update(_ settings: LiveSettings) async throws -> LiveSettings { settings }
}
