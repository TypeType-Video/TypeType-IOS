import XCTest
@testable import TypeTypeIOS

final class LiveShareURLBuilderTests: XCTestCase {
  func testBuildsPublicInstanceWatchURL() throws {
    let source = "https://www.youtube.com/watch?v=abc&list=def"
    let url = try XCTUnwrap(
      LiveShareURLBuilder.video(
        serverURL: URL(string: "https://watch.typetype.video/api/"),
        sourceURL: source
      )
    )
    let components = try XCTUnwrap(
      URLComponents(url: url, resolvingAgainstBaseURL: false)
    )

    XCTAssertEqual(components.path, "/watch")
    XCTAssertEqual(
      components.queryItems?.first(where: { $0.name == "v" })?.value,
      source
    )
  }

  func testFallsBackToSourceWithoutInstance() throws {
    let source = "https://www.nicovideo.jp/watch/sm9"

    XCTAssertEqual(
      LiveShareURLBuilder.video(
        serverURL: nil,
        sourceURL: source
      )?.absoluteString,
      source
    )
  }

  func testATwitchLinkOpensTheTwitchPageOfTheInstance() {
    let server = URL(string: "https://watch.example.com/api")
    let expected = [
      "https://www.twitch.tv/nasa": "https://watch.example.com/twitch/watch?c=nasa",
      "https://www.twitch.tv/videos/42": "https://watch.example.com/twitch/watch?v=42",
      "https://clips.twitch.tv/BrightMoon": "https://watch.example.com/twitch/watch?clip=BrightMoon",
    ]
    for (source, shared) in expected {
      let url = LiveShareURLBuilder.video(serverURL: server, sourceURL: source)
      XCTAssertEqual(url?.absoluteString, shared)
      XCTAssertEqual(url.flatMap(LiveTwitchLink.target(for:)), URL(string: source).flatMap(LiveTwitchLink.target(for:)))
    }
  }

  func testOnlyWhatMakesSenseIsOffered() {
    let live = LiveTwitchPlayback.item(liveOf: "nasa", channelName: "NASA", avatarURL: "", title: "Launch")
    XCTAssertFalse(live.belongsToLibrary)
    XCTAssertFalse(live.isDownloadable)
    XCTAssertFalse(live.canBeMarkedWatched)
    for link in [LiveTwitchLink.video("42"), .clip("BrightMoon")] {
      let item = LiveTwitchPlayback.item(for: link)
      XCTAssertFalse(item.belongsToLibrary)
      XCTAssertFalse(item.isDownloadable)
      XCTAssertTrue(item.canBeMarkedWatched)
    }
  }
}
