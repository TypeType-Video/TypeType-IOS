import XCTest
@testable import TypeTypeIOS

@MainActor
final class LivePlayerStageTests: XCTestCase {
  func testAPageThatClosesTakesItsShadeWithIt() {
    let stage = LivePlayerStage()
    stage.open(from: nil, reduced: true)
    stage.dim(true, reduced: true)
    stage.leave(reduced: false)
    XCTAssertEqual(stage.pose.flight, 0)
    XCTAssertEqual(stage.pose.lights, 0)
  }

  func testReducedMotionFadesInPlaceInsteadOfTravelling() {
    let stage = LivePlayerStage()
    stage.open(from: CGRect(x: 10, y: 300, width: 200, height: 112), reduced: true)
    XCTAssertEqual(stage.pose.flight, 1)
    XCTAssertEqual(stage.veil, 1)
    stage.leave(reduced: true)
    XCTAssertEqual(stage.pose.flight, 1)
    XCTAssertEqual(stage.veil, 0)
    stage.open(from: nil, reduced: false)
    XCTAssertEqual(stage.veil, 1)
  }

  func testADockedBarStaysWhenThePageLeaves() {
    let stage = LivePlayerStage()
    stage.open(from: nil, reduced: true)
    stage.settle(docked: true, reduced: true)
    stage.leave(reduced: true)
    XCTAssertEqual(stage.pose.dock, 1)
    XCTAssertEqual(stage.pose.flight, 1)
  }
}
