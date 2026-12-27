import XCTest
@testable import TypeTypeIOS

final class LiveTwitchUnfinishedTests: XCTestCase {
  func testKeepsTheLastViewingOfEachRecordingLeftBeforeItsEnd() {
    let items = [
      item("https://www.twitch.tv/videos/1", progress: 4_000),
      item("https://www.twitch.tv/videos/1", progress: 100),
      item("https://www.youtube.com/watch?v=abc", progress: 4_000),
      item("https://www.twitch.tv/somebody", progress: 4_000),
      item("https://www.twitch.tv/videos/2", progress: 0),
      item("https://www.twitch.tv/videos/3", progress: 7_190),
      item("https://www.twitch.tv/videos/4", progress: 4_000, hidden: true),
      item("https://www.twitch.tv/videos/5", progress: 6_000),
    ]
    let kept = LiveTwitchUnfinishedModel.unfinished(in: items, thresholdPercent: 0)
    XCTAssertEqual(kept.map(\.url), ["https://www.twitch.tv/videos/1", "https://www.twitch.tv/videos/5"])
    XCTAssertEqual(kept.first?.progress, 4_000)
    XCTAssertEqual(LiveTwitchUnfinishedModel.unfinished(in: items, thresholdPercent: 80).map(\.url), ["https://www.twitch.tv/videos/1"])
  }

  private func item(_ url: String, progress: Int64, hidden: Bool = false) -> LiveHistoryItem {
    LiveHistoryItem(id: UUID().uuidString, url: url, title: "", duration: 7_200, progress: progress, hiddenFromContinue: hidden)
  }
}

final class LiveStreamFiguresTests: XCTestCase {
  private let now = Date(timeIntervalSince1970: 1_000_000)

  func testTheDelayComesFromTheTimeCarriedByTheStream() {
    XCTAssertEqual(LiveStreamFigures.delay(playing: now.addingTimeInterval(-7.5), now: now), 7.5)
    XCTAssertNil(LiveStreamFigures.delay(playing: nil, now: now))
    XCTAssertNil(LiveStreamFigures.delay(playing: now.addingTimeInterval(3), now: now))
    XCTAssertNil(LiveStreamFigures.delay(playing: now.addingTimeInterval(-9_000), now: now))
  }

  func testTheBitrateIsWhatWasReceivedPerSecondOfPicture() {
    XCTAssertEqual(LiveStreamFigures.bitsPerSecond(bytes: 7_500_000, mediaSeconds: 10), 6_000_000)
    XCTAssertNil(LiveStreamFigures.bitsPerSecond(bytes: 0, mediaSeconds: 10))
    XCTAssertNil(LiveStreamFigures.bitsPerSecond(bytes: 10, mediaSeconds: 0))
  }

  func testOnlyWhatIsLoadedAroundThePositionCountsAsAhead() {
    XCTAssertEqual(LiveStreamFigures.ahead(of: 12, loaded: [0...5, 10...14.5]), 2.5)
    XCTAssertNil(LiveStreamFigures.ahead(of: 7, loaded: [0...5, 10...14.5]))
  }

  func testAFigureNobodyMeasuredIsNotWritten() {
    let figures = LiveStreamFigures()
    XCTAssertNil(figures.delayText)
    XCTAssertNil(figures.pictureText)
    XCTAssertNil(figures.bitrateText)
    XCTAssertNil(figures.aheadText)
    XCTAssertEqual(LiveStreamFigures(lines: 720).pictureText, "720p")
  }
}

final class LiveTwitchChatLiftTests: XCTestCase {
  func testTheChatStopsAboveTheHighestCoverAndKeepsSomeRoom() {
    XCTAssertEqual(LiveTwitchChatLift.lift(bottom: 810, height: 500, covers: [nil, nil]), 0)
    XCTAssertEqual(LiveTwitchChatLift.lift(bottom: 810, height: 500, covers: [490, 560]), 320)
    XCTAssertEqual(LiveTwitchChatLift.lift(bottom: 810, height: 500, covers: [900, nil]), 0)
    XCTAssertEqual(LiveTwitchChatLift.lift(bottom: 810, height: 500, covers: [40, nil]), 380)
  }
}
