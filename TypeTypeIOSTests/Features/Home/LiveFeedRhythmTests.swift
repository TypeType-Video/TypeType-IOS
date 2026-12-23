import XCTest
@testable import TypeTypeIOS

final class LiveFeedRhythmTests: XCTestCase {
  func testALargeCardLeadsEachGroupOfThree() {
    XCTAssertEqual((0..<7).map(LiveFeedRhythm.format), [.large, .row, .row, .large, .row, .row, .large])
  }
}
