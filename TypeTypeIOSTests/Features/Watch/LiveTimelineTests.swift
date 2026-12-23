import XCTest

@testable import TypeTypeIOS

final class LiveTimelineTests: XCTestCase {
  private let duration: TimeInterval = 400

  func testChaptersCutTheLineAndTinyOnesJoinTheOneBefore() {
    let strokes = LiveTimelineMath.strokes(starts: [0, 100, 101, 200], duration: duration, width: 400)
    XCTAssertEqual(strokes.map(\.lowerBound), [0, 100, 200])
    XCTAssertEqual(strokes.map(\.upperBound), [97, 197, 400])
  }

  func testAVideoWithoutChaptersIsOneStroke() {
    XCTAssertEqual(LiveTimelineMath.strokes(starts: [], duration: duration, width: 300), [0...300])
  }

  func testPositionsStayInsideTheVideo() {
    XCTAssertEqual(LiveTimelineMath.position(at: -20, width: 400, duration: duration), 0)
    XCTAssertEqual(LiveTimelineMath.position(at: 900, width: 400, duration: duration), duration)
    XCTAssertEqual(LiveTimelineMath.fraction(of: 10, in: 0), 0)
  }

  func testATapGoesWhereItLands() {
    var grip = LiveTimelineGrip()
    XCTAssertEqual(move(&grip, x: 100, y: 20, by: .zero), 100)
  }

  func testASwipeAcrossTheBarChangesNothing() {
    var grip = LiveTimelineGrip()
    XCTAssertNotNil(move(&grip, x: 100, y: 20, by: .zero))
    XCTAssertNil(move(&grip, x: 102, y: 40, by: CGSize(width: 2, height: 20)))
    XCTAssertNil(move(&grip, x: 180, y: 60, by: CGSize(width: 80, height: 40)))
  }

  func testAFingerAwayFromTheBarMovesFinerWithoutAJump() {
    var grip = LiveTimelineGrip()
    XCTAssertEqual(move(&grip, x: 200, y: 20, by: CGSize(width: 100, height: 0)), 200)
    XCTAssertEqual(move(&grip, x: 200, y: -100, by: CGSize(width: 100, height: -120)), 200)
    XCTAssertTrue(grip.isFine)
    XCTAssertEqual(move(&grip, x: 240, y: -100, by: CGSize(width: 140, height: -120)), 210)
  }

  private func move(_ grip: inout LiveTimelineGrip, x: CGFloat, y: CGFloat, by translation: CGSize) -> TimeInterval? {
    grip.move(to: CGPoint(x: x, y: y), translation: translation, width: 400, height: 40, duration: duration)
  }
}
