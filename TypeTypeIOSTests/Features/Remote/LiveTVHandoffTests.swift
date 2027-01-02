import XCTest
@testable import TypeTypeIOS

@MainActor
final class LiveTVHandoffTests: XCTestCase {
  private let link = "https://www.youtube.com/watch?v=abcdefghijk"
  private let tv = HandoffTransport()
  private let service = HandoffService()
  private var endings: [LiveTVHandoff.Ending] = []
  private var positions: [TimeInterval?] = []

  func testAClosedTVOpensThenPlaysTheVideo() async throws {
    let ticks = HandoffTicks()
    let handoff = makeHandoff(start: 42) { try await ticks.next() }
    handoff.begin()
    try await waitUntil { self.tv.isWatched && !self.service.sent.isEmpty }
    XCTAssertEqual(service.sent, [.open(url: link, positionMs: 42_000)])

    tv.show("standby")
    tv.show("home")
    tv.show("player", video: "https://youtu.be/abcdefghijk", position: 50_000)
    try await waitUntil { handoff.phase == .playing }
    XCTAssertEqual(handoff.duration, 300)

    tv.leave()
    try await waitUntil { self.tv.openings == 2 }
    XCTAssertTrue(endings.isEmpty)
    await ticks.run()
    try await waitUntil { !self.endings.isEmpty }
    XCTAssertEqual(endings, [.left])
    XCTAssertEqual(try XCTUnwrap(positions.first ?? nil), 50, accuracy: 2)
  }

  func testAClosedTVMayDropItsLineWhileItOpens() async throws {
    let ticks = HandoffTicks()
    let handoff = makeHandoff { try await ticks.next() }
    handoff.begin()
    try await waitUntil { self.tv.openings == 1 }
    tv.show("standby")
    tv.leave()
    try await waitUntil { self.tv.openings == 2 }
    tv.cut()
    try await waitUntil { self.tv.openings == 3 }
    XCTAssertTrue(endings.isEmpty)
    XCTAssertEqual(handoff.phase, .opening)

    tv.show("player", video: "https://example.com/the-same-video-written-otherwise", position: 1_000)
    try await waitUntil { handoff.phase == .playing }
    await ticks.run()
    try await Task.sleep(for: .milliseconds(100))
    tv.show("player", video: "https://www.youtube.com/watch?v=another0000", position: 2_000)
    try await waitUntil { !self.endings.isEmpty }
    XCTAssertEqual(endings, [.moved])
  }

  func testAnOpenTVThatLeavesFreesThePhone() async throws {
    let ticks = HandoffTicks()
    let handoff = makeHandoff(screen: .home) { try await ticks.next() }
    handoff.begin()
    try await waitUntil { self.tv.isWatched }
    tv.leave()
    try await waitUntil { self.tv.openings == 2 }
    XCTAssertTrue(endings.isEmpty)
    await ticks.run()
    try await waitUntil { !self.endings.isEmpty }
    XCTAssertEqual(endings, [.left])
  }

  func testAShortAbsenceOfTheTVIsNotAnEnd() async throws {
    let ticks = HandoffTicks()
    let handoff = makeHandoff(screen: .home) { try await ticks.next() }
    handoff.begin()
    try await waitUntil { self.tv.isWatched }
    tv.show("player", video: link, position: 80_000)
    try await waitUntil { handoff.phase == .playing }

    tv.cut()
    try await waitUntil { self.tv.openings == 2 }
    tv.leave()
    try await waitUntil { self.tv.openings == 3 }
    tv.show("player", video: link, position: 90_000)
    try await waitUntil { handoff.remote.state.positionMs == 90_000 }
    await ticks.run()
    try await Task.sleep(for: .milliseconds(100))
    XCTAssertTrue(endings.isEmpty)
    XCTAssertEqual(handoff.phase, .playing)
  }

  func testATVThatOpensOnItsLastVideoStillGetsToTheOneSent() async throws {
    let handoff = makeHandoff()
    handoff.begin()
    try await waitUntil { self.tv.isWatched }
    tv.show("player", video: "https://www.youtube.com/watch?v=another0000", position: 700_000)
    try await waitUntil { handoff.phase == .playing }
    XCTAssertEqual(handoff.position(at: Date()), 0)
    XCTAssertEqual(handoff.duration, 0)
    tv.show("home")
    try await waitUntil { handoff.phase == .opening }
    tv.show("player")
    tv.show("player", video: link, position: 5_000)
    try await waitUntil { handoff.phase == .playing && handoff.remote.state.positionMs == 5_000 }
    XCTAssertTrue(endings.isEmpty)

    handoff.takeBack()
    XCTAssertEqual(endings, [.takenBack])
    XCTAssertEqual(try XCTUnwrap(positions.first ?? nil), 5, accuracy: 2)
  }

  func testTheOldPlaceOfThePhoneIsNotSavedWhileTheTVPlays() async throws {
    let dependencies = AppDependencies.live(
      orientationLock: LiveOrientationLock(), backgroundRefresh: LiveBackgroundRefreshCoordinator(), crashReports: LiveCrashReportArchive()
    )
    let player = LivePlayerController(video: LiveVideoItemFixture.make(id: "a", url: link), dependencies: dependencies)
    player.position = 40
    player.handOver(makeHandoff(), toasts: nil)
    XCTAssertEqual(player.lastHistoryProgress, 40)

    player.position = 60
    player.flushHistory()
    XCTAssertEqual(player.lastHistoryProgress, 40)
    player.stop()
    XCTAssertEqual(player.lastHistoryProgress, 40)
  }

  func testWhatTheTVPlayedBeforeIsNotTheVideoSent() async throws {
    let before = "https://www.youtube.com/watch?v=another0000"
    let handoff = makeHandoff(screen: .player, playing: before)
    handoff.begin()
    try await waitUntil { self.tv.isWatched }

    tv.show("player", video: before, position: 9_000)
    try await waitUntil { handoff.remote.state.positionMs == 9_000 }
    XCTAssertEqual(handoff.phase, .opening)
    tv.show("player", video: link, position: 1_000)
    try await waitUntil { handoff.phase == .playing }
    XCTAssertTrue(endings.isEmpty)
  }

  func testAnotherVideoOnTheTVFreesThePhoneAtTheLastPlace() async throws {
    let handoff = makeHandoff()
    handoff.begin()
    try await waitUntil { self.tv.isWatched }
    tv.show("player", video: link, position: 80_000)
    tv.show("player")
    try await waitUntil { handoff.phase == .playing }

    tv.show("player", video: link, position: 81_000)
    tv.show("player", video: "https://www.youtube.com/watch?v=another0000", position: 3_000)
    try await waitUntil { !self.endings.isEmpty }
    XCTAssertEqual(endings, [.moved])
    XCTAssertEqual(try XCTUnwrap(positions.first ?? nil), 81, accuracy: 2)
  }

  func testATVThatStopsTheVideoFreesThePhone() async throws {
    let handoff = makeHandoff()
    handoff.begin()
    try await waitUntil { self.tv.isWatched }
    tv.show("player", video: link, position: 80_000)
    tv.show("screensaver", video: link, position: 81_000)
    try await waitUntil { handoff.remote.state.screen == .screensaver }
    XCTAssertTrue(endings.isEmpty)
    tv.show("home")
    try await waitUntil { !self.endings.isEmpty }
    XCTAssertEqual(endings, [.stopped])
  }

  func testASilentTVIsNotWaitedForWithoutEnd() async throws {
    let ticks = HandoffTicks()
    await ticks.run()
    let handoff = makeHandoff { try await ticks.next() }
    handoff.begin()
    try await waitUntil { !self.endings.isEmpty }
    XCTAssertEqual(endings, [.silent])
    let count = await ticks.count
    XCTAssertEqual(count, LiveTVHandoff.patience)
  }

  func testATVThatIsGoneRefusesTheVideo() async throws {
    service.failure = .offline
    makeHandoff().begin()
    try await waitUntil { !self.endings.isEmpty }
    XCTAssertEqual(endings, [.offline])
  }

  func testThePlayerSteersTheTVAndNeverPlaysHere() async throws {
    let dependencies = AppDependencies.live(
      orientationLock: LiveOrientationLock(), backgroundRefresh: LiveBackgroundRefreshCoordinator(), crashReports: LiveCrashReportArchive()
    )
    let player = LivePlayerController(video: LiveVideoItemFixture.make(id: "a", url: link), dependencies: dependencies)
    addTeardownBlock { @MainActor in player.stop() }
    player.settings.disableWatchHistory = true
    let handoff = makeHandoff()
    player.handOver(handoff, toasts: nil)
    try await waitUntil { self.tv.isWatched }
    tv.show("player", video: link, position: 80_000)
    try await waitUntil { handoff.phase == .playing }

    player.togglePlayback()
    player.seek(to: 100)
    player.playIfActive()
    player.resume()
    try await waitUntil { self.service.sent.count == 3 }
    XCTAssertTrue(service.sent.contains(.pause))
    XCTAssertTrue(service.sent.contains(.seek(positionMs: 100_000)))
    XCTAssertEqual(player.player.timeControlStatus, .paused)

    handoff.takeBack()
    XCTAssertFalse(player.isOnTV)
    XCTAssertEqual(player.requestedStart ?? 0, 100, accuracy: 2)
    try await waitUntil { self.service.sent.filter { $0 == .pause }.count == 2 }
  }

  func testTheSameVideoIsRecognisedUnderItsOtherAddresses() {
    let same = [
      (link, "https://m.youtube.com/shorts/abcdefghijk"), (link, "https://youtu.be/abcdefghijk?t=4"),
      ("https://www.twitch.tv/SomeOne", "https://m.twitch.tv/someone"), ("https://www.twitch.tv/videos/123", "https://twitch.tv/videos/123?t=1h"),
      ("https://www.nicovideo.jp/watch/sm9", "https://nico.ms/sm9"),
      ("https://www.bilibili.com/video/BV1xx411c7mD", "https://m.bilibili.com/video/BV1xx411c7mD/?p=1"),
    ]
    for (first, second) in same { XCTAssertTrue(LiveRemoteVideoIdentity.matches(first, second), "\(first) \(second)") }
    let other = [
      (link, "https://www.youtube.com/watch?v=another0000"), ("https://www.twitch.tv/someone", "https://www.twitch.tv/videos/123"),
      ("https://www.bilibili.com/video/BV1xx411c7mD?p=1", "https://www.bilibili.com/video/BV1xx411c7mD?p=2"),
    ]
    for (first, second) in other { XCTAssertFalse(LiveRemoteVideoIdentity.matches(first, second), "\(first) \(second)") }
  }

  @discardableResult
  private func makeHandoff(
    start: TimeInterval? = nil, screen: LiveRemoteScreen = .standby, playing: String? = nil,
    tick: @escaping @Sendable () async throws -> Void = { try await Task.sleep(for: .seconds(60)) }
  ) -> LiveTVHandoff {
    let video = playing.map { LiveRemoteVideo(url: $0, title: "Before", channel: "Channel", thumbnail: "") }
    let handoff = LiveTVHandoff(
      url: link, start: start, device: LiveRemoteState(deviceID: "tv-12345678", name: "Living room", screen: screen, video: video),
      service: service, streams: LiveRemoteStreams(transport: tv, pause: { _ in try await Task.sleep(for: .milliseconds(1)) }), tick: tick
    )
    handoff.onEnd = { [weak self] ending, position in
      self?.endings.append(ending)
      self?.positions.append(position)
    }
    addTeardownBlock { @MainActor in handoff.cancel() }
    return handoff
  }

  private func waitUntil(_ condition: @MainActor () -> Bool, file: StaticString = #filePath, line: UInt = #line) async throws {
    for _ in 0..<300 where !condition() { try await Task.sleep(for: .milliseconds(10)) }
    XCTAssertTrue(condition(), file: file, line: line)
  }
}

// Everyone waiting gets the same tick: a loop that ran ahead would end a long count before a shorter one.
private actor HandoffTicks {
  private(set) var count = 0
  private var waiting: [CheckedContinuation<Void, Never>] = []

  func run() {
    Task { [weak self] in
      while let self {
        try await Task.sleep(for: .milliseconds(2))
        await self.advance()
      }
    }
  }

  func next() async throws {
    await withCheckedContinuation { waiting.append($0) }
    try Task.checkCancellation()
  }

  private func advance() {
    guard !waiting.isEmpty else { return }
    count += 1
    let released = waiting
    waiting = []
    released.forEach { $0.resume() }
  }
}

private final class HandoffTransport: LiveRemoteTransport, @unchecked Sendable {
  private let lock = NSLock()
  private var events: AsyncThrowingStream<UInt8, Error>.Continuation?
  private var opened = 0

  var isWatched: Bool { lock.withLock { events != nil } }
  var openings: Int { lock.withLock { opened } }

  func openRemoteCommands(deviceID: String, name: String) async throws -> AsyncThrowingStream<UInt8, Error> {
    throw URLError(.unsupportedURL)
  }

  func openRemoteEvents(deviceID: String) async throws -> AsyncThrowingStream<UInt8, Error> {
    AsyncThrowingStream { continuation in lock.withLock { (events, opened) = (continuation, opened + 1) } }
  }

  func show(_ screen: String, video: String? = nil, position: Int = 0) {
    let shown = video.map { #"{"url":"\#($0)","title":"Title","channel":"Channel","thumbnail":""}"# } ?? "null"
    send("event: state\ndata: {\"deviceId\":\"tv-12345678\",\"name\":\"Living room\",\"screen\":\"\(screen)\",\"video\":\(shown),"
      + "\"positionMs\":\(position),\"durationMs\":300000,\"playing\":\(video != nil),\"updatedAt\":1}\n\n")
  }

  func leave() { send("event: gone\ndata: {}\n\n") }

  func cut() { lock.withLock { events?.finish(throwing: URLError(.networkConnectionLost)) } }

  private func send(_ text: String) {
    lock.withLock { text.utf8.forEach { events?.yield($0) } }
  }
}

@MainActor
private final class HandoffService: LiveRemoteServiceProtocol {
  var failure: LiveRemoteFailure?
  private(set) var sent: [LiveRemoteCommand] = []

  func devices() async throws -> [LiveRemoteState] { [] }

  func send(_ command: LiveRemoteCommand, to deviceID: String) async throws {
    if let failure { throw failure }
    sent.append(command)
  }

  func publish(_ state: LiveRemoteState) async throws {}
}
