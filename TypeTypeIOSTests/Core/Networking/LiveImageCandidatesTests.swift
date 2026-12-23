import XCTest

@testable import TypeTypeIOS

final class LiveImageCandidatesTests: XCTestCase {
  func testAMissingYouTubeSizeFallsBackToSmallerOnes() throws {
    let asked = try XCTUnwrap(URL(string: "https://i.ytimg.com/vi/aqz-KE-bpKQ/hq720.jpg?sqp=abc&rs=def"))
    XCTAssertEqual(LiveImageCandidates.all(for: asked).map(\.absoluteString), [
      "https://i.ytimg.com/vi/aqz-KE-bpKQ/hq720.jpg?sqp=abc&rs=def",
      "https://i.ytimg.com/vi/aqz-KE-bpKQ/sddefault.jpg",
      "https://i.ytimg.com/vi/aqz-KE-bpKQ/hqdefault.jpg",
      "https://i.ytimg.com/vi/aqz-KE-bpKQ/mqdefault.jpg",
    ])
  }

  func testOtherPicturesHaveNoOtherAddress() throws {
    let avatar = try XCTUnwrap(URL(string: "https://yt3.ggpht.com/abc=s88"))
    XCTAssertEqual(LiveImageCandidates.all(for: avatar), [avatar])
    let proxied = try XCTUnwrap(URL(string: "https://example.org/proxy/image?url=x"))
    XCTAssertEqual(LiveImageCandidates.all(for: proxied), [proxied])
  }

  func testRetriesGetRarerAndStop() {
    XCTAssertEqual(LiveImageRetry.delays, LiveImageRetry.delays.sorted())
    XCTAssertLessThanOrEqual(LiveImageRetry.delays.count, 5)
  }
}
