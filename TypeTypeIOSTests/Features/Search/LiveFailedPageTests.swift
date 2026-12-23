import SwiftUI
import XCTest
@testable import TypeTypeIOS

@MainActor
final class LiveFailedPageTests: XCTestCase {
  private let video = #"{"id":"a","title":"A","url":"https://www.youtube.com/watch?v=a","duration":600}"#

  func testSearchAsksOnceThenWaitsForATap() async {
    let page = #"{"items":[\#(video)],"nextpage":"two","isCorrectedSearch":false,"playlists":[],"channels":[]}"#
    let client = client("/search", page)
    let viewModel = search(client)
    await viewModel.submit("cats")
    await check(client, "/search", page, viewModel.loadMore, failed: { viewModel.moreFailed })
    XCTAssertEqual(viewModel.results.count, 1)
  }

  func testAChannelAsksOnceThenWaitsForATap() async {
    let page = """
      {"name":"A","description":"","avatarUrl":"","bannerUrl":"","subscriberCount":0,"isVerified":false,
      "videos":[\(video)],"nextpage":"two"}
      """
    let client = client("/channel/page", page)
    let viewModel = LiveChannelViewModel(
      channelURL: "https://www.youtube.com/@a", channelService: LiveChannelService(apiClient: client),
      subscriptionsService: LiveSubscriptionsService(apiClient: client), pushNotificationsService: nil,
      pushNotificationsEnabled: false
    )
    await viewModel.reloadChannel()
    await check(client, "/channel/page", page, viewModel.loadMore, failed: { viewModel.moreFailed })
    XCTAssertEqual(viewModel.state, .loaded)
  }

  func testTheHomeAsksOnceThenWaitsForATap() async {
    let page = #"{"items":[\#(video)],"nextCursor":"two","hasMore":true}"#
    let client = client("/recommendations/home", page)
    let viewModel = LiveHomeViewModel(
      service: HomeFeedService(apiClient: client), historyService: LiveHistoryService(apiClient: client),
      settingsService: LiveSettingsService(apiClient: client), serviceSelection: selection(client)
    )
    await viewModel.reload()
    await check(client, "/recommendations/home", page, viewModel.loadMore, failed: { viewModel.moreFailed })
    XCTAssertEqual(viewModel.videos.count, 1)
  }

  func testSubscriptionsKeepTheirVideosAndAskOnce() async {
    let page = #"{"videos":[\#(video)],"nextpage":"two","refreshing":false}"#
    let client = client("/subscriptions/feed", page)
    client.answer("/subscriptions", "[]")
    client.answer("/subscriptions/groups", "[]")
    client.answer("/subscriptions/group-memberships/page", #"{"items":[],"total":0}"#)
    let viewModel = LiveSubscriptionsViewModel(service: LiveSubscriptionsService(apiClient: client))
    await viewModel.reload()
    await check(client, "/subscriptions/feed", page, viewModel.loadMore, failed: { viewModel.moreFailed })
    XCTAssertEqual(viewModel.state, .loaded)
    XCTAssertEqual(viewModel.videos.count, 1)
  }

  func testAFeedRebuiltOverAndOverIsReadAgainOnce() async {
    let client = SubscriptionsAlwaysRebuilt(video: video)
    let viewModel = LiveSubscriptionsViewModel(service: LiveSubscriptionsService(apiClient: client))
    await viewModel.reload()
    for _ in 0..<5 { await viewModel.loadMore() }
    XCTAssertEqual(client.pagesAsked, 2)
    XCTAssertTrue(viewModel.moreFailed)
  }

  func testNotificationsAskOnceWithoutAnAlert() async {
    let page = #"{"items":[],"unreadCount":0,"nextpage":1}"#
    let client = client("/notifications", page)
    let service = LiveNotificationsService(apiClient: client)
    let viewModel = LiveNotificationsViewModel(
      service: service, notificationCenter: LiveNotificationCenter(service: service)
    )
    await viewModel.reload()
    await check(client, "/notifications", page, viewModel.loadMore, failed: { viewModel.moreFailed })
    XCTAssertNil(viewModel.errorMessage)
  }

  func testCommentsStayOnScreenAndAskOnce() async {
    let page = #"{"comments":[],"nextpage":"two","commentsDisabled":false}"#
    let client = client("/comments", page)
    let viewModel = LiveCommentsViewModel(
      videoURL: "https://www.youtube.com/watch?v=a", commentsService: LiveCommentsService(apiClient: client),
      settingsService: LiveSettingsService(apiClient: client)
    )
    await viewModel.reload()
    await check(client, "/comments", page, viewModel.loadMore, failed: { viewModel.moreFailed })
    XCTAssertEqual(viewModel.state, .loaded)
  }

  func testShortsDoNotAskAgainRightAfterAFailure() async throws {
    var asked = 0
    let shorts = [LiveVideoItemFixture.make(id: "one", isShort: true)]
    let client = client("/none", "")
    let feed = LiveShortsFeed(
      settingsService: LiveSettingsService(apiClient: client), shorts: shorts, next: .recommendations("two")
    ) { _ in
      asked += 1
      throw NetworkError.statusCode(422, nil, code: nil)
    }
    for _ in 0..<5 { await feed.loadMoreIfNeeded(after: shorts[0]) }
    XCTAssertEqual(asked, 1)
  }

  // The list on screen is what flooded the server: its trigger asked again as soon as the failure came back.
  func testAVisibleListSendsOneRequestWhenItsNextPageFails() async throws {
    let page = #"{"items":[\#(video)],"nextpage":"two","isCorrectedSearch":false,"playlists":[],"channels":[]}"#
    let client = client("/search", page)
    let viewModel = search(client)
    await viewModel.submit("cats")
    client.answer("/search", status: 422)
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 800))
    window.rootViewController = UIHostingController(rootView: FailingList(viewModel: viewModel))
    window.isHidden = false
    defer { window.isHidden = true }
    try await Task.sleep(for: .seconds(1.5))
    XCTAssertTrue(viewModel.moreFailed)
    XCTAssertEqual(count(client, "/search"), 2)
  }

  private func check(
    _ client: JSONClientStub, _ path: String, _ page: String, _ loadMore: (Bool) async -> Void,
    failed: () -> Bool, file: StaticString = #filePath, line: UInt = #line
  ) async {
    XCTAssertEqual(count(client, path), 1, file: file, line: line)
    client.answer(path, status: 422)
    for _ in 0..<5 { await loadMore(false) }
    XCTAssertEqual(count(client, path), 2, file: file, line: line)
    XCTAssertTrue(failed(), file: file, line: line)
    await loadMore(true)
    XCTAssertEqual(count(client, path), 3, file: file, line: line)
    XCTAssertTrue(failed(), file: file, line: line)
    client.answer(path, page)
    await loadMore(true)
    XCTAssertEqual(count(client, path), 4, file: file, line: line)
    XCTAssertFalse(failed(), file: file, line: line)
  }

  private func count(_ client: JSONClientStub, _ path: String) -> Int {
    client.endpoints.filter { $0.path == path }.count
  }

  private func client(_ path: String, _ page: String) -> JSONClientStub {
    let client = JSONClientStub([path: (200, page)])
    if let settings = try? JSONEncoder().encode(LiveSettings()) {
      client.answer("/settings", String(decoding: settings, as: UTF8.self))
    }
    return client
  }

  private func search(_ client: JSONClientStub) -> LiveSearchViewModel {
    LiveSearchViewModel(
      searchService: LiveSearchService(apiClient: client),
      historyService: LiveSearchHistoryService(apiClient: client), serviceSelection: selection(client)
    )
  }

  private func selection(_ client: JSONClientStub) -> LiveServiceSelection {
    let defaults = UserDefaults(suiteName: "LiveFailedPageTests.\(UUID().uuidString)") ?? .standard
    let selection = LiveServiceSelection(settingsService: LiveSettingsService(apiClient: client), defaults: defaults)
    selection.configure(supportedServiceIDs: [0])
    return selection
  }
}

private struct FailingList: View {
  @ObservedObject var viewModel: LiveSearchViewModel

  var body: some View {
    ScrollView {
      LiveIncrementalLoadingTrigger(
        canLoadMore: viewModel.canLoadMore, isLoading: viewModel.isLoadingMore, hasFailed: viewModel.moreFailed,
        label: "Loading more", identifier: "more",
        retry: { Task { await viewModel.loadMore(retrying: true) } },
        action: { Task { await viewModel.loadMore() } }
      )
    }
  }
}

private final class SubscriptionsAlwaysRebuilt: APIClient, @unchecked Sendable {
  private let stub: JSONClientStub
  private let refusal = JSONClientStub(["/subscriptions/feed": (409, "")])

  init(video: String) {
    stub = JSONClientStub([
      "/subscriptions/feed": (200, #"{"videos":[\#(video)],"nextpage":"two","refreshing":false}"#),
      "/subscriptions": (200, "[]"),
      "/subscriptions/groups": (200, "[]"),
      "/subscriptions/group-memberships/page": (200, #"{"items":[],"total":0}"#),
    ])
  }

  var pagesAsked: Int { refusal.endpoints.count }

  func request<T: Decodable>(_ endpoint: APIEndpoint, as type: T.Type) async throws -> T {
    try await client(for: endpoint).request(endpoint, as: type)
  }

  func request(_ endpoint: APIEndpoint) async throws {
    try await client(for: endpoint).request(endpoint)
  }

  func requestData(_ endpoint: APIEndpoint) async throws -> Data {
    try await client(for: endpoint).requestData(endpoint)
  }

  private func client(for endpoint: APIEndpoint) -> JSONClientStub {
    endpoint.queryItems.contains { $0.name == "cursor" } ? refusal : stub
  }
}
