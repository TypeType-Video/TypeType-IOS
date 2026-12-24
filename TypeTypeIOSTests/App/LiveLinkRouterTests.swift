import XCTest
@testable import TypeTypeIOS

@MainActor
final class LiveLinkRouterTests: XCTestCase {
  private var played: [String] = []
  private var roomsMade = 0
  private var asked: [URL] = []

  private func router(_ destination: LiveMediaLinkDestination?) -> LiveLinkRouter {
    LiveLinkRouter(
      resolve: { _ in destination }, play: { self.played.append($0.url) }, makeRoom: { self.roomsMade += 1 },
      askToLeave: { self.asked.append($0) }
    )
  }

  func testALinkTheAppCannotShowAsksBeforeLeaving() async throws {
    let router = router(nil)
    let address = try XCTUnwrap(URL(string: "https://example.com/page"))

    var closed = 0
    router.open(address) { closed += 1 }
    for _ in 0..<50 where asked.isEmpty { await Task.yield() }

    XCTAssertEqual(asked, [address])
    XCTAssertEqual(closed, 0)
    XCTAssertNil(router.pending)
    XCTAssertEqual(roomsMade, 0)
  }

  func testALinkTheAppShowsClosesItsSheetFirst() async throws {
    let video = LiveVideoItemFixture.make()
    var closed = 0
    router(.video(video)).open(try XCTUnwrap(URL(string: video.url))) { closed += 1 }
    for _ in 0..<50 where played.isEmpty { await Task.yield() }

    XCTAssertEqual(closed, 1)
    XCTAssertEqual(played, [video.url])
    XCTAssertTrue(asked.isEmpty)
  }

  func testAVideoLinkCarriesItsMoment() {
    let moments: [String: TimeInterval?] = [
      "t=53": 53, "t=53s": 53, "t=1m23s": 83, "t=2m": 120, "t=1h2m3s": 3_723, "start=40": 40, "t=": nil, "t=soon": nil, "v=1": nil,
    ]
    for (query, seconds) in moments {
      XCTAssertEqual(LiveLinkedMoment.seconds(in: "https://youtu.be/aqz-KE-bpKQ?\(query)"), seconds, query)
    }
  }

  func testAVideoLinkPlaysWithoutTouchingThePages() {
    let video = LiveVideoItemFixture.make()
    router(nil).open(.video(video))
    XCTAssertEqual(played, [video.url])
    XCTAssertEqual(roomsMade, 0)
  }

  func testTheFirstPageTakesTheRouteOnce() {
    let router = router(nil)
    router.openChannel("https://www.youtube.com/channel/one")

    XCTAssertEqual(roomsMade, 1)
    XCTAssertEqual(router.take(), .channel("https://www.youtube.com/channel/one"))
    XCTAssertNil(router.take())
  }

  func testARouteNobodyTakesOpensAbove() async throws {
    let router = router(nil)
    router.openChannel("https://www.youtube.com/channel/one")
    try await Task.sleep(for: .milliseconds(900))
    XCTAssertEqual(router.orphan, .channel("https://www.youtube.com/channel/one"))
  }
}
