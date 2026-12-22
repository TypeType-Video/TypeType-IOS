import XCTest
@testable import TypeTypeIOS

final class LiveTwitchSpotlightTests: XCTestCase {
  func testAFollowedLiveComesFirst() throws {
    let spotlight = LiveTwitchSpotlight(followed: try lives("a", "b"), followedAnswered: true)
    XCTAssertEqual(spotlight.stream?.id, "a")
    XCTAssertEqual(spotlight.others.map(\.id), ["b"])
  }

  func testWithoutFollowedLiveNoCardShows() {
    let spotlight = LiveTwitchSpotlight(followed: [], followedAnswered: true)
    XCTAssertNil(spotlight.stream)
    XCTAssertTrue(spotlight.others.isEmpty)
    XCTAssertFalse(spotlight.isWaiting)
  }

  func testNothingIsChosenBeforeTheFollowedChannelsAnswer() {
    let spotlight = LiveTwitchSpotlight(followed: [], followedAnswered: false)
    XCTAssertNil(spotlight.stream)
    XCTAssertTrue(spotlight.isWaiting)
  }

  private func lives(_ ids: String...) throws -> [LiveTwitchStream] {
    try ids.map { id in
      try JSONDecoder().decode(LiveTwitchStream.self, from: Data(#"{"id":"\#(id)","user":{"id":"\#(id)","login":"\#(id)"}}"#.utf8))
    }
  }
}
