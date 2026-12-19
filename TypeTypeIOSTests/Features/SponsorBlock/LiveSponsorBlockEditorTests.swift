import XCTest
@testable import TypeTypeIOS

@MainActor
final class LiveSponsorBlockEditorTests: XCTestCase {
  private let known = #"{"segments":[{"startTime":5000,"endTime":9000,"category":"sponsor","action":"skip","uuid":"one"}],"available":true}"#

  func testNothingLeavesBeforeTheNoticeIsAccepted() async throws {
    let sender = SenderStub()
    let editor = try makeEditor(sender)
    fill(editor)
    await editor.send()
    await editor.load()
    await editor.vote(.up, on: try XCTUnwrap(editor.segments.first))
    XCTAssertEqual(sender.calls, [])
  }

  func testASentSegmentStaysListedWhenTheInstanceDoesNotKnowItYet() async throws {
    let sender = SenderStub()
    let editor = try makeEditor(sender)
    var shown: [LiveSponsorBlockSegment] = []
    editor.onSent = { shown.append($0) }
    editor.acceptNotice()
    fill(editor)
    await editor.send()
    XCTAssertEqual(editor.sending, .sent)
    XCTAssertEqual(sender.calls, ["submit me"])
    XCTAssertEqual(editor.segments.map(\.uuid), ["one", "new"])
    XCTAssertEqual(shown.map(\.uuid), ["new"])
    XCTAssertEqual(editor.start, "")
  }

  func testARefusedVoteGoesBackAndSaysWhy() async throws {
    let sender = SenderStub()
    let editor = try makeEditor(sender)
    editor.acceptNotice()
    await editor.load()
    let segment = try XCTUnwrap(editor.segments.first)
    await editor.vote(.up, on: segment)
    XCTAssertEqual(editor.votes["one"], .up)
    sender.failure = LiveSponsorBlockRefusal(status: 403, message: "No")
    await editor.vote(.down, on: segment)
    XCTAssertEqual(editor.votes["one"], .up)
    XCTAssertEqual(editor.voteError, "No")
  }

  func testTheSameVoteTwiceTakesItBack() async throws {
    let sender = SenderStub()
    let editor = try makeEditor(sender)
    editor.acceptNotice()
    await editor.load()
    let segment = try XCTUnwrap(editor.segments.first)
    await editor.vote(.up, on: segment)
    await editor.vote(.up, on: segment)
    XCTAssertEqual(sender.calls, ["vote 1 me", "vote 20 me"])
  }

  func testAnInstanceWithoutTheRouteOffersNothing() async throws {
    let editor = try makeEditor(SenderStub(), answers: [:])
    await editor.load()
    XCTAssertFalse(editor.isAvailable)
  }

  private func fill(_ editor: LiveSponsorBlockEditorViewModel) {
    editor.start = "0:20"
    editor.end = "0:30"
    editor.category = "intro"
  }

  private func makeEditor(
    _ sender: SenderStub,
    answers: [String: (status: Int, body: String)]? = nil
  ) throws -> LiveSponsorBlockEditorViewModel {
    let suite = "sponsorblock-\(UUID().uuidString)"
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    addTeardownBlock { defaults.removePersistentDomain(forName: suite) }
    let client = JSONClientStub(answers ?? [
      "/sponsorblock/segments": (200, known),
      "/sponsorblock/identity": (200, #"{"userId":"me"}"#),
    ])
    return LiveSponsorBlockEditorViewModel(
      videoID: "video", duration: 60, service: LiveSponsorBlockService(apiClient: client), sender: sender, defaults: defaults
    )
  }
}

private final class SenderStub: LiveSponsorBlockSending {
  var calls: [String] = []
  var failure: Error?

  func submit(_ draft: LiveSponsorBlockDraft, videoID: String, duration: TimeInterval, userID: String) async throws -> LiveSponsorBlockSegment? {
    if let failure { throw failure }
    calls.append("submit \(userID)")
    return draft.segment(uuid: "new")
  }

  func vote(_ vote: LiveSponsorBlockVote, uuid: String, videoID: String, userID: String) async throws {
    if let failure { throw failure }
    calls.append("vote \(vote.rawValue) \(userID)")
  }
}
