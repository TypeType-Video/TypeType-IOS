import XCTest
@testable import TypeTypeIOS

final class LiveSubscriptionDayTests: XCTestCase {
  private var calendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    return calendar
  }

  func testTheFeedIsCutIntoDaysInItsOwnOrder() {
    let noon: Int64 = 1_785_067_200_000
    let videos = [video("a", noon), video("b", noon - 3_600_000), video("c", noon - 86_400_000), video("d", nil)]
    let days = LiveSubscriptionDay.days(of: videos, calendar: calendar)
    XCTAssertEqual(days.map { $0.videos.map(\.id) }, [["a", "b"], ["c"], ["d"]])
    XCTAssertEqual(days.last?.place, .undated)
  }

  func testWhatIsOnAirStandsFirst() {
    let live = LiveTwitchPlayback.item(liveOf: "nasa", channelName: "NASA", avatarURL: "", title: "Station")
    let days = LiveSubscriptionDay.days(of: [video("a", 1_785_067_200_000), live], calendar: calendar)
    XCTAssertEqual(days.first?.place, .live)
    XCTAssertEqual(days.count, 2)
  }

  private func video(_ id: String, _ publishedAt: Int64?) -> LiveVideoItem {
    LiveVideoItemFixture.make(id: id, publishedAt: publishedAt)
  }
}
