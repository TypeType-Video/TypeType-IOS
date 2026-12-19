import XCTest
@testable import TypeTypeIOS

final class LiveSponsorBlockDraftTests: XCTestCase {
  func testTimesAreReadTheWayPeopleWriteThem() {
    XCTAssertEqual(LiveSponsorBlockTime.milliseconds("1:23"), 83_000)
    XCTAssertEqual(LiveSponsorBlockTime.milliseconds("1:02:03.5"), 3_723_500)
    XCTAssertEqual(LiveSponsorBlockTime.milliseconds("83,25"), 83_250)
    for wrong in ["", "1:75", "1:75:00", "abc", "1:", "-3", "1:2:3:4", "1.5:00"] {
      XCTAssertNil(LiveSponsorBlockTime.milliseconds(wrong), wrong)
    }
  }

  func testAWrittenTimeReadsBackTheSame() {
    for value in [0, 83_000, 83_250, 3_723_500] as [Double] {
      XCTAssertEqual(LiveSponsorBlockTime.milliseconds(LiveSponsorBlockTime.text(value)), value)
    }
    XCTAssertEqual(LiveSponsorBlockTime.text(3_723_500), "1:02:03.500")
  }

  func testASegmentStaysInsideTheVideoAndEndsAfterItsStart() {
    XCTAssertNotNil(LiveSponsorBlockDraft(start: "0:10", end: "0:20", category: "sponsor", duration: 20))
    XCTAssertNotNil(LiveSponsorBlockDraft(start: "0:10", end: "0:21", category: "sponsor", duration: 20))
    XCTAssertNil(LiveSponsorBlockDraft(start: "0:10", end: "0:22", category: "sponsor", duration: 20))
    XCTAssertNil(LiveSponsorBlockDraft(start: "0:20", end: "0:10", category: "sponsor", duration: 60))
  }

  func testAHighlightIsOneMoment() {
    let segment = LiveSponsorBlockDraft(start: "0:30", end: "", category: "poi_highlight", duration: 60)?.segment(uuid: "a")
    XCTAssertEqual(segment, LiveSponsorBlockSegment(startTime: 30_000, endTime: 30_000, category: "poi_highlight", action: "poi", uuid: "a"))
  }

  func testAnIdentityMustBeLongEnough() {
    XCTAssertTrue(LiveSponsorBlockService.isValidIdentity(String(repeating: "a-_9", count: 8)))
    XCTAssertFalse(LiveSponsorBlockService.isValidIdentity("short"))
    XCTAssertFalse(LiveSponsorBlockService.isValidIdentity(String(repeating: "é", count: 40)))
  }
}
