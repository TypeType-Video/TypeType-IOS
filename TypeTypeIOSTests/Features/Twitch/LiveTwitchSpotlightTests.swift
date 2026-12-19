import XCTest
@testable import TypeTypeIOS

final class LiveTwitchSpotlightTests: XCTestCase {
  func testAFollowedLiveComesFirst() throws {
    let spotlight = LiveTwitchSpotlight(
      followed: try lives("a", "b"), followedAnswered: true, popular: try lives("c"), popularAnswered: true
    )
    XCTAssertEqual(spotlight.stream?.id, "a")
    XCTAssertEqual(spotlight.others.map(\.id), ["b"])
  }

  func testWithoutFollowedLiveTheMostPopularOneShows() throws {
    let spotlight = LiveTwitchSpotlight(
      followed: [], followedAnswered: true, popular: try lives("c", "d"), popularAnswered: true
    )
    XCTAssertEqual(spotlight.stream?.id, "c")
    XCTAssertTrue(spotlight.others.isEmpty)
  }

  func testNothingIsChosenBeforeTheFollowedChannelsAnswer() throws {
    let spotlight = LiveTwitchSpotlight(
      followed: [], followedAnswered: false, popular: try lives("c"), popularAnswered: true
    )
    XCTAssertNil(spotlight.stream)
    XCTAssertTrue(spotlight.isWaiting)
  }

  func testNoLiveAtAllStopsWaiting() {
    let spotlight = LiveTwitchSpotlight(followed: [], followedAnswered: true, popular: [], popularAnswered: true)
    XCTAssertNil(spotlight.stream)
    XCTAssertFalse(spotlight.isWaiting)
  }

  private func lives(_ ids: String...) throws -> [LiveTwitchStream] {
    try ids.map { id in
      try JSONDecoder().decode(LiveTwitchStream.self, from: Data(#"{"id":"\#(id)","user":{"id":"\#(id)","login":"\#(id)"}}"#.utf8))
    }
  }
}
