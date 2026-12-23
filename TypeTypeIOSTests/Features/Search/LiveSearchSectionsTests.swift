import XCTest
@testable import TypeTypeIOS

final class LiveSearchSectionsTests: XCTestCase {
  func testAnswersAreSortedByKindInTheirOrder() {
    let channel = LiveChannelResult(
      id: "c", name: "Blender", url: "", thumbnailURL: "", description: "", subscriberCount: 0, streamCount: 0, isVerified: true
    )
    let sections = LiveSearchSections([
      .video(LiveVideoItemFixture.make(id: "1")), .channel(channel), .video(LiveVideoItemFixture.make(id: "2")),
    ])
    XCTAssertEqual(sections.videos.map(\.id), ["1", "2"])
    XCTAssertEqual(sections.channels, [channel])
    XCTAssertTrue(sections.playlists.isEmpty)
  }
}
