import XCTest
@testable import TypeTypeIOS

final class LiveWatchTabTests: XCTestCase {
  func testChaptersOnlyAppearWhenThereAreSome() {
    XCTAssertEqual(LiveWatchTab.available(upNext: true, comments: true, chapters: false), [.upNext, .comments])
    XCTAssertEqual(LiveWatchTab.available(upNext: true, comments: true, chapters: true), [.upNext, .comments, .chapters])
    XCTAssertEqual(LiveWatchTab.available(upNext: false, comments: false, chapters: false), [])
  }

  func testATabThatGoesLeavesThePageOnTheFirstOne() {
    XCTAssertEqual([LiveWatchTab.upNext, .comments].showing(.comments), .comments)
    XCTAssertEqual([LiveWatchTab.upNext, .comments].showing(.chapters), .upNext)
    XCTAssertEqual([LiveWatchTab.comments].showing(.upNext), .comments)
    XCTAssertNil([LiveWatchTab]().showing(.upNext))
  }
}
