import XCTest
@testable import TypeTypeIOS

@MainActor
final class LiveHomeMusicSettingTests: XCTestCase {
  private let settings = MusicSettingsStub()
  private let feed = MusicFeedStub()

  func testHidingMusicReloadsHome() async throws {
    let viewModel = makeViewModel()
    await viewModel.reload()

    announce(hidden: true)

    try await waitUntil { self.feed.calls == 2 && viewModel.state == .loaded }
    XCTAssertEqual(viewModel.hidesMusic, true)
  }

  func testAnotherSettingLeavesHomeAlone() async throws {
    let viewModel = makeViewModel()
    await viewModel.reload()

    settings.value.hideComments = true
    NotificationCenter.default.post(name: .liveSettingsDidChange, object: settings.value)

    try await Task.sleep(for: .milliseconds(100))
    XCTAssertEqual(feed.calls, 1)
  }

  func testHomeNeverOpenedWaitsForItsFirstLoad() async throws {
    let viewModel = makeViewModel()

    announce(hidden: true)

    try await Task.sleep(for: .milliseconds(100))
    XCTAssertEqual(viewModel.state, .idle)
    XCTAssertEqual(feed.calls, 0)
  }

  private func announce(hidden: Bool) {
    settings.value.hideMusicOnHome = hidden
    NotificationCenter.default.post(name: .liveSettingsDidChange, object: settings.value)
  }

  private func makeViewModel() -> LiveHomeViewModel {
    settings.value.hideMusicOnHome = false
    return LiveHomeViewModel(
      service: feed,
      historyService: MusicHistoryStub(),
      settingsService: settings,
      serviceSelection: LiveServiceSelection(
        settingsService: settings,
        defaults: UserDefaults(suiteName: "LiveHomeMusicSettingTests.\(UUID().uuidString)") ?? .standard
      )
    )
  }

  private func waitUntil(_ condition: @MainActor () -> Bool) async throws {
    for _ in 0..<200 where !condition() {
      try await Task.sleep(for: .milliseconds(10))
    }
    XCTAssertTrue(condition())
  }
}

@MainActor
private final class MusicSettingsStub: LiveSettingsServiceProtocol {
  var value = LiveSettings()

  func settings() async throws -> LiveSettings { value }

  func update(_ settings: LiveSettings) async throws -> LiveSettings { settings }
}

private final class MusicFeedStub: HomeFeedServiceProtocol {
  private let lock = NSLock()
  private var count = 0

  var calls: Int { lock.withLock { count } }

  func recommendations(serviceID: Int, intent: String, limit: Int, cursor: String?) async throws -> HomeRecommendationsPage {
    lock.withLock { count += 1 }
    return HomeRecommendationsPage(items: [LiveVideoItemFixture.make()], nextCursor: nil, hasMore: false)
  }
}

private final class MusicHistoryStub: LiveHistoryServiceProtocol {
  func history(query: String?, from: Int64?, to: Int64?, limit: Int, offset: Int) async throws -> [LiveHistoryItem] { [] }

  func add(video: LiveVideoItem, progress: Int64) async throws -> LiveHistoryItem {
    LiveHistoryItem(id: video.url, url: video.url, title: video.title)
  }

  func remove(id: String) async throws {}

  func clear() async throws {}
}
