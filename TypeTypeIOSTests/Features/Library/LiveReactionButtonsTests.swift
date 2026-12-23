import XCTest
@testable import TypeTypeIOS

@MainActor
final class LiveReactionButtonsTests: XCTestCase {
  private let url = "https://www.youtube.com/watch?v=video-1"

  func testTheCountIsTheOneOfTheServiceOrNothing() {
    XCTAssertEqual(LiveReactionButtons.countText(150), "150")
    XCTAssertNil(LiveReactionButtons.countText(0))
    XCTAssertNil(LiveReactionButtons.countText(-1))
  }

  func testLikingThenRemovingTheLike() async {
    let model = model(client())
    await model.toggle(.like)
    XCTAssertEqual(model.reaction, .like)
    await model.toggle(.like)
    XCTAssertNil(model.reaction)
    XCTAssertNil(model.errorMessage)
  }

  func testGoingFromOneSideToTheOther() async {
    let model = model(client())
    await model.toggle(.like)
    await model.toggle(.dislike)
    XCTAssertEqual(model.reaction, .dislike)
    await model.toggle(.like)
    XCTAssertEqual(model.reaction, .like)
  }

  func testARefusalPutsTheOldSideBackAndSaysSo() async {
    let client = client()
    let model = model(client)
    await model.toggle(.like)
    client.answer("/dislikes/\(url)", status: 500)
    await model.toggle(.dislike)
    XCTAssertEqual(model.reaction, .like)
    XCTAssertNotNil(model.errorMessage)
  }

  func testAnInstanceWithoutDislikesOffersOneSide() async {
    let client = client()
    client.answer("/dislikes", status: 404)
    let model = model(client)
    XCTAssertTrue(model.offersDislike)
    await model.prepare()
    XCTAssertFalse(model.offersDislike)
  }

  private func client() -> JSONClientStub {
    JSONClientStub([
      "/favorites/\(url)": (201, #"{"videoUrl":"\#(url)","favoritedAt":1}"#), "/dislikes/\(url)": (201, "{}"),
      "/dislikes": (200, "[]"), "/favorites/status": (200, #"{"isFavorite":false}"#),
    ])
  }

  private func model(_ client: JSONClientStub) -> LiveVideoLibraryActionsViewModel {
    let library = LiveLibraryService(apiClient: client)
    return LiveVideoLibraryActionsViewModel(
      video: LiveVideoItemFixture.make(url: url), library: library,
      reactions: LiveVideoReactions(library: library, dislikes: LiveDislikesService(apiClient: client))
    )
  }
}
