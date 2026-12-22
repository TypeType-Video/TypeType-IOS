import XCTest
@testable import TypeTypeIOS

final class LivePlayerPageAspectTests: XCTestCase {
  func testUnknownSizeKeepsSixteenByNine() {
    XCTAssertEqual(LivePlayerPageAspect.ratio(width: 0, height: 0), 16 / 9, accuracy: 0.0001)
  }

  func testWideVideoFollowsThePicture() {
    XCTAssertEqual(LivePlayerPageAspect.ratio(width: 3840, height: 1920), 2, accuracy: 0.0001)
  }

  func testVerticalVideoIsClampedToFourByThree() {
    XCTAssertEqual(LivePlayerPageAspect.ratio(width: 1080, height: 1920), 4 / 3, accuracy: 0.0001)
  }

  func testUltraWideVideoIsClamped() {
    XCTAssertEqual(LivePlayerPageAspect.ratio(width: 3200, height: 1000), 2.4, accuracy: 0.0001)
  }

  func testCinemaScopeFilmsKeepTheirShape() {
    XCTAssertEqual(LivePlayerPageAspect.ratio(width: 1920, height: 800), 2.4, accuracy: 0.0001)
    XCTAssertEqual(LivePlayerPageAspect.ratio(width: 2048, height: 858), 2048 / 858, accuracy: 0.0001)
  }

  func testAWidePageNeverGetsATallerFrameThanSixteenByNine() {
    XCTAssertEqual(LivePlayerPageAspect.fitted(4 / 3, wide: true), 16 / 9, accuracy: 0.0001)
    XCTAssertEqual(LivePlayerPageAspect.fitted(2.4, wide: true), 2.4, accuracy: 0.0001)
    XCTAssertEqual(LivePlayerPageAspect.fitted(4 / 3, wide: false), 4 / 3, accuracy: 0.0001)
  }
}
