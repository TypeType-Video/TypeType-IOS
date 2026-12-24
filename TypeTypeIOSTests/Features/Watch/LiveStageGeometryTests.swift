import XCTest

@testable import TypeTypeIOS

final class LiveStageGeometryTests: XCTestCase {
  private var phone: LiveStageGeometry {
    LiveStageGeometry(size: CGSize(width: 390, height: 844), top: 47, bottom: 34, tabBar: 83)
  }

  func testThePictureRestsAtTheTopOfThePage() {
    let video = phone.video(LiveStagePose())
    XCTAssertEqual(video.minY, 47, accuracy: 0.01)
    XCTAssertEqual(video.width, 390, accuracy: 0.01)
    XCTAssertEqual(video.height, 390 * 9 / 16, accuracy: 0.01)
    XCTAssertEqual(phone.sheet(LiveStagePose()), phone.screen)
  }

  func testTheDockedPictureFitsTheBarAboveTheTabs() {
    let video = phone.video(LiveStagePose(dock: 1))
    XCTAssertTrue(phone.bar.contains(video))
    XCTAssertLessThanOrEqual(phone.bar.maxY, 844 - 83)
    XCTAssertEqual(phone.sheet(LiveStagePose(dock: 1)).minY, phone.bar.minY, accuracy: 0.01)
  }

  func testTheSheetFollowsTheFingerPointForPoint() {
    let halfway = LiveStagePose(dock: 200 / phone.dockTravel)
    XCTAssertEqual(phone.sheet(halfway).minY, 200, accuracy: 0.01)
  }

  func testThePictureNeverJumpsOnItsWayDown() {
    var last = phone.video(LiveStagePose())
    for step in 1...200 {
      let next = phone.video(LiveStagePose(dock: CGFloat(step) / 200))
      XCTAssertGreaterThanOrEqual(next.minY, last.minY - 0.01)
      XCTAssertLessThan(next.minY - last.minY, 8)
      XCTAssertLessThan(last.width - next.width, 6)
      XCTAssertEqual(next.width / next.height, 16 / 9, accuracy: 0.01)
      last = next
    }
  }

  func testAWidePictureKeepsItsShapeInTheBar() {
    var wide = phone
    wide.aspectRatio = 2.39
    let video = wide.video(LiveStagePose(dock: 1))
    XCTAssertEqual(video.width / video.height, 2.39, accuracy: 0.01)
    XCTAssertTrue(wide.barVideo.insetBy(dx: -0.01, dy: -0.01).contains(video))
  }

  func testThePlayerStartsFromTheTouchedCard() {
    var opening = phone
    opening.origin = CGRect(x: 16, y: 500, width: 160, height: 90)
    XCTAssertEqual(opening.sheet(LiveStagePose(flight: 0)), opening.origin)
    XCTAssertEqual(opening.video(LiveStagePose(flight: 0)).minY, 500, accuracy: 0.01)
    XCTAssertEqual(opening.video(LiveStagePose(flight: 1)), phone.pageVideo)
  }

  func testThePageStaysTiedToThePictureAllTheWay() {
    var opening = phone
    opening.origin = CGRect(x: 16, y: 500, width: 160, height: 90)
    let poses = (0...50).map { LiveStagePose(flight: CGFloat($0) / 50) } + (0...50).map { LiveStagePose(dock: CGFloat($0) / 50) }
    for pose in poses {
      let page = opening.page(pose), video = opening.video(pose), sheet = opening.sheet(pose), rest = opening.pageVideo
      XCTAssertEqual(page.origin.x + rest.minX * page.scale, video.minX, accuracy: 0.01)
      XCTAssertEqual(page.origin.x + rest.maxX * page.scale, video.maxX, accuracy: 0.01)
      XCTAssertEqual(page.origin.y + rest.maxY * page.scale, video.maxY, accuracy: 0.01)
      XCTAssertEqual(page.origin.x + page.window.minX * page.scale, sheet.minX, accuracy: 0.01)
      XCTAssertEqual(page.origin.x + page.window.maxX * page.scale, sheet.maxX, accuracy: 0.01)
    }
    XCTAssertEqual(opening.page(LiveStagePose()), LiveStagePageFrame(scale: 1, origin: .zero, window: phone.screen))
  }

  func testNoEmptyBandOpensBesideThePictureOnAWidePage() {
    let wide = LiveStageGeometry(size: CGSize(width: 1210, height: 834), top: 24, bottom: 20, sideColumn: 380, isWide: true)
    for step in 0...50 {
      let pose = LiveStagePose(dock: CGFloat(step) / 50)
      XCTAssertEqual(wide.sheet(pose).minX, wide.video(pose).minX, accuracy: 0.01)
      XCTAssertGreaterThanOrEqual(wide.sheet(pose).maxX, wide.video(pose).maxX - 0.01)
    }
  }

  func testTheCornersGrowWithoutAStep() {
    XCTAssertEqual(phone.videoCorner(LiveStagePose()), 0)
    var last: CGFloat = 0
    for step in 1...100 {
      let next = phone.videoCorner(LiveStagePose(dock: CGFloat(step) / 100))
      XCTAssertLessThan(abs(next - last), 1)
      last = next
    }
  }
}

final class LiveStageRulesTests: XCTestCase {
  private let page = LiveStageGeometry(size: CGSize(width: 390, height: 844), top: 47, bottom: 34, tabBar: 83)

  private func track(from start: CGPoint, moved: CGPoint, isMini: Bool = false, atTop: Bool = true) -> LiveStageGesture.Track? {
    LiveStageRules.track(
      from: start, moved: moved, geometry: page, isMini: isMini, growsToFullscreen: true, contentIsAtTop: atTop
    )
  }

  func testDownOnThePictureShrinksAndUpGrows() {
    XCTAssertEqual(track(from: CGPoint(x: 200, y: 120), moved: CGPoint(x: 2, y: 12)), .dock)
    XCTAssertEqual(track(from: CGPoint(x: 200, y: 120), moved: CGPoint(x: 2, y: -12)), .lights)
    XCTAssertNil(track(from: CGPoint(x: 200, y: 120), moved: CGPoint(x: 14, y: 3)))
  }

  func testThePageOnlyShrinksFromItsTop() {
    XCTAssertEqual(track(from: CGPoint(x: 200, y: 500), moved: CGPoint(x: 0, y: 12)), .dock)
    XCTAssertNil(track(from: CGPoint(x: 200, y: 500), moved: CGPoint(x: 0, y: 12), atTop: false))
    XCTAssertNil(track(from: CGPoint(x: 200, y: 500), moved: CGPoint(x: 0, y: -12)))
  }

  func testTheTimelineKeepsItsOwnTouches() {
    XCTAssertNil(track(from: CGPoint(x: 200, y: page.pageVideo.maxY + 10), moved: CGPoint(x: 0, y: 12)))
  }

  func testTheBarOpensUpwardsAndLeavesDownwards() {
    XCTAssertEqual(track(from: CGPoint(x: 200, y: 720), moved: CGPoint(x: 0, y: -12), isMini: true), .dock)
    XCTAssertEqual(track(from: CGPoint(x: 200, y: 720), moved: CGPoint(x: 0, y: 12), isMini: true), .drop)
  }

  private func scenes(from start: CGPoint, moved: CGPoint, full: Bool) -> LiveStageGesture.Track? {
    var geometry = full ? LiveStageGeometry(size: CGSize(width: 844, height: 390)) : page
    geometry.isFullscreen = full
    return LiveStageRules.track(
      from: start, moved: moved, geometry: geometry, isMini: false, growsToFullscreen: true, contentIsAtTop: true, showsScenes: true
    )
  }

  func testOpenChaptersGoAwayBeforeFullScreenDoes() {
    let down = CGPoint(x: 0, y: 12)
    XCTAssertEqual(scenes(from: CGPoint(x: 422, y: 100), moved: down, full: true), .scenes)
    XCTAssertEqual(scenes(from: CGPoint(x: 80, y: 320), moved: down, full: true), .scenes)
    XCTAssertNil(scenes(from: CGPoint(x: 422, y: 200), moved: down, full: true))
    XCTAssertNil(scenes(from: CGPoint(x: 80, y: 320), moved: CGPoint(x: 12, y: 2), full: true))
  }

  func testOnThePageChaptersFoldBackUpToTheBar() {
    let strip = CGPoint(x: 200, y: page.pageVideo.maxY + 120)
    XCTAssertEqual(scenes(from: strip, moved: CGPoint(x: 0, y: -12), full: false), .scenes)
    XCTAssertEqual(scenes(from: strip, moved: CGPoint(x: 0, y: 12), full: false), .dock)
    XCTAssertNil(track(from: strip, moved: CGPoint(x: 0, y: -12)))
  }

  func testAFlickDecidesByItsSpeed() {
    XCTAssertTrue(LiveStageRules.lands(at: 0.1, velocity: 2))
    XCTAssertFalse(LiveStageRules.lands(at: 0.8, velocity: -2))
    XCTAssertTrue(LiveStageRules.lands(at: 0.5, velocity: 0))
    XCTAssertFalse(LiveStageRules.lands(at: 0.2, velocity: 0))
  }
}
