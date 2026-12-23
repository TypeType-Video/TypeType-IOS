import XCTest
@testable import TypeTypeIOS

final class LiveSABRSessionStartTests: XCTestCase {
  func testSoundAndPictureShareTheSessionBeingOpened() async throws {
    let service = SlowCreationService()
    let session = LiveSABRPlaybackSession(service: service, preparation: LiveSABRPlaybackSessionTests.preparation())

    let first = Task { try await session.start() }
    await service.waitForCreation()
    let second = Task { try await session.snapshot() }
    // The second request runs on the session's actor before the first one gets its answer.
    await service.letLateRequestsArrive(on: session)
    service.answer()

    _ = try await first.value
    _ = try await second.value
    XCTAssertEqual(service.requestedCreations, 1)
  }

  func testReleaseStopsASessionStillOpening() async {
    let service = SlowCreationService()
    let session = LiveSABRPlaybackSession(service: service, preparation: LiveSABRPlaybackSessionTests.preparation())
    let start = Task { try await session.start() }
    await service.waitForCreation()

    await session.release()
    service.answer()

    let result = await start.result
    XCTAssertThrowsError(try result.get())
    XCTAssertEqual(service.releasedSessionIDs, ["recovered"])
  }
}

private final class SlowCreationService: RecoveryPlaybackService, @unchecked Sendable {
  private let asked = AsyncStream.makeStream(of: Void.self)
  private let answered = AsyncStream.makeStream(of: Void.self)
  private let lock = NSLock()
  private var creations = 0

  var requestedCreations: Int { lock.withLock { creations } }

  func waitForCreation() async {
    for await _ in asked.stream { break }
  }

  func answer() {
    answered.continuation.finish()
  }

  func letLateRequestsArrive(on session: LiveSABRPlaybackSession) async {
    for _ in 0..<50 {
      _ = await session.isReleased
      await Task.yield()
    }
  }

  override func createSABRPlayback(
    videoID: String,
    request: LiveSABRPlaybackRequest
  ) async throws -> LiveSABRPlaybackControl {
    lock.withLock { creations += 1 }
    asked.continuation.yield()
    for await _ in answered.stream {}
    // "initial" is the session the parent service refuses: start from the one it accepts.
    if createdVideoItags.isEmpty { _ = try await super.createSABRPlayback(videoID: videoID, request: request) }
    return try await super.createSABRPlayback(videoID: videoID, request: request)
  }
}
