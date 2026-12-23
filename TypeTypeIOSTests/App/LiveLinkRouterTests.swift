import XCTest
@testable import TypeTypeIOS

@MainActor
final class LiveLinkRouterTests: XCTestCase {
  private var played: [String] = []
  private var roomsMade = 0

  private func router(_ destination: LiveMediaLinkDestination?) -> LiveLinkRouter {
    LiveLinkRouter(resolve: { _ in destination }, play: { self.played.append($0.url) }, makeRoom: { self.roomsMade += 1 })
  }

  func testALinkTheAppCannotShowAsksBeforeLeaving() async throws {
    let router = router(nil)
    let address = try XCTUnwrap(URL(string: "https://example.com/page"))

    router.open(address)
    for _ in 0..<50 where router.external == nil { await Task.yield() }

    XCTAssertEqual(router.external, address)
    XCTAssertNil(router.pending)
    XCTAssertEqual(roomsMade, 0)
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
