import XCTest
@testable import TypeTypeIOS

final class LiveHistoryTimeLeftTests: XCTestCase {
  private let english = Locale(identifier: "en_US")

  func testTheTimeLeftIsSaidInHoursAndMinutes() {
    XCTAssertTrue(left(duration: 5_400, progress: 600).contains("1 hr, 20 min"))
  }

  func testTheLastMinuteAndAnOvershootHaveTheirOwnWords() {
    let words = left(duration: 600, progress: 560)
    XCTAssertFalse(words.contains("0"))
    XCTAssertEqual(left(duration: 600, progress: 900), words)
  }

  private func left(duration: Int64, progress: Int64) -> String {
    LiveHistoryItem(id: "1", url: "", title: "", duration: duration, progress: progress).timeLeft(locale: english)
  }
}
