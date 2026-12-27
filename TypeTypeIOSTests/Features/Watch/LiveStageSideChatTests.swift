import XCTest
@testable import TypeTypeIOS

final class LiveStageSideChatTests: XCTestCase {
  private var sideways: LiveStageGeometry {
    LiveStageGeometry(size: CGSize(width: 874, height: 402), bottom: 21, side: 62, isFullscreen: true)
  }

  func testAPictureAloneFillsTheScreen() {
    XCTAssertEqual(sideways.video(LiveStagePose()), sideways.screen)
  }

  func testTheChatAndTheCameraLeaveTheSamePictureOnBothSides() {
    let width = LiveTwitchSideChat.width(in: sideways.size)
    var leading = sideways
    leading.cameraLeads = true
    leading.sideChat = width
    var trailing = sideways
    trailing.sideChat = width + 62
    XCTAssertEqual(leading.fullscreenVideo.minX, 62)
    XCTAssertEqual(trailing.fullscreenVideo.minX, 0)
    XCTAssertEqual(leading.fullscreenVideo.width, trailing.fullscreenVideo.width, accuracy: 0.01)
    XCTAssertEqual(leading.fullscreenVideo.maxX, 874 - width, accuracy: 0.01)
  }

  func testAnUprightScreenHasNoRoomBesideThePicture() {
    XCTAssertEqual(LiveTwitchSideChat.width(in: CGSize(width: 402, height: 874)), 0)
    XCTAssertEqual(LiveTwitchSideChat.width(in: CGSize(width: 667, height: 375)), 250)
    XCTAssertEqual(LiveTwitchSideChat.width(in: CGSize(width: 1_366, height: 1_024)), 360)
  }

  func testAFingerInTheChatScrollsItInsteadOfLeavingFullScreen() {
    var geometry = sideways
    geometry.sideChat = 350
    XCTAssertEqual(track(from: CGPoint(x: 262, y: 150), geometry), .pull)
    XCTAssertNil(track(from: CGPoint(x: 560, y: 150), geometry))
  }

  func testThePageGoesDownFromTheLineUnderALive() {
    var page = LiveStageGeometry(size: CGSize(width: 390, height: 844), top: 47)
    let under = CGPoint(x: 100, y: page.pageVideo.maxY + 20)
    XCTAssertNil(track(from: under, page))
    page.hasTimeline = false
    XCTAssertEqual(track(from: under, page), .dock)
  }

  private func track(from start: CGPoint, _ geometry: LiveStageGeometry) -> LiveStageGesture.Track? {
    LiveStageRules.track(
      from: start, moved: CGPoint(x: 0, y: 30), geometry: geometry, isMini: false, growsToFullscreen: true, contentIsAtTop: true
    )
  }
}
