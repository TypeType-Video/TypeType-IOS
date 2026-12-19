import XCTest
@testable import TypeTypeIOS

final class LiveSponsorBlockSenderTests: XCTestCase {
  override func tearDown() {
    URLProtocolStub.reset()
    super.tearDown()
  }

  func testASegmentGoesStraightToSponsorBlock() async throws {
    var sent: URLRequest?
    let sender = try makeSender(status: 200, body: #"[{"UUID":"new-one"}]"#) { sent = $0 }
    let draft = try XCTUnwrap(LiveSponsorBlockDraft(start: "0:10", end: "0:20.5", category: "sponsor", duration: 60))
    let segment = try await sender.submit(draft, videoID: "video", duration: 60, userID: "me")
    XCTAssertEqual(segment?.uuid, "new-one")
    let request = try XCTUnwrap(sent)
    XCTAssertEqual(request.httpMethod, "POST")
    XCTAssertEqual(request.url?.host, "sponsor.example.test")
    XCTAssertNil(request.value(forHTTPHeaderField: "Cookie"))
    let query = self.query(request)
    XCTAssertEqual(query["videoID"], "video")
    XCTAssertEqual(query["userID"], "me")
    XCTAssertEqual(query["startTime"], "10.000")
    XCTAssertEqual(query["endTime"], "20.500")
    XCTAssertEqual(query["actionType"], "skip")
    XCTAssertEqual(query["userAgent"], "TypeType-iOS/9.9")
  }

  func testASegmentAlreadyKnownIsNoError() async throws {
    let sender = try makeSender(status: 409, body: "Duplicate")
    let draft = try XCTUnwrap(LiveSponsorBlockDraft(start: "0:10", end: "0:20", category: "sponsor", duration: 60))
    let segment = try await sender.submit(draft, videoID: "video", duration: 60, userID: "me")
    XCTAssertNil(segment)
  }

  func testARefusalSaysWhyUnlessItIsAWebPage() async throws {
    for (body, expected) in [("You are voting too fast", "You are voting too fast"), ("<html>", nil)] as [(String, String?)] {
      let sender = try makeSender(status: 403, body: body)
      do {
        try await sender.vote(.up, uuid: "one", videoID: "video", userID: "me")
        XCTFail("A refusal must be an error.")
      } catch {
        XCTAssertEqual(error as? LiveSponsorBlockRefusal, LiveSponsorBlockRefusal(status: 403, message: expected))
      }
    }
  }

  func testAVoteNamesItsSegment() async throws {
    var sent: URLRequest?
    try await makeSender(status: 200, body: "OK") { sent = $0 }.vote(.down, uuid: "one", videoID: "video", userID: "me")
    let request = try XCTUnwrap(sent)
    XCTAssertEqual(query(request)["UUID"], "one")
    XCTAssertEqual(query(request)["type"], "0")
  }

  private func query(_ request: URLRequest) -> [String: String] {
    let items = request.url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false)?.queryItems } ?? []
    return Dictionary(items.map { ($0.name, $0.value ?? "") }) { first, _ in first }
  }

  private func makeSender(status: Int, body: String, seen: @escaping (URLRequest) -> Void = { _ in }) throws -> LiveSponsorBlockSender {
    URLProtocolStub.register { request in
      seen(request)
      let url = try XCTUnwrap(request.url)
      return (try XCTUnwrap(HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)), Data(body.utf8))
    }
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [URLProtocolStub.self]
    return try XCTUnwrap(LiveSponsorBlockSender(
      address: "https://sponsor.example.test/api", version: "9.9", session: URLSession(configuration: configuration)
    ))
  }
}
