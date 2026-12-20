import XCTest
@testable import TypeTypeIOS

@MainActor
final class LiveHistoryViewModelTests: XCTestCase {
  func testLoadDeduplicatesAndRemoveMutatesVisibleHistory() async {
    let first = history(id: "one", url: "https://video.test/one")
    let duplicate = history(id: "two", url: first.url)
    let service = HistoryStub(pages: [[first, duplicate]])
    let viewModel = LiveHistoryViewModel(service: service, watchProgress: LiveWatchProgressStore())

    await viewModel.reload()
    await viewModel.remove(first)

    XCTAssertEqual(viewModel.state, .loaded)
    XCTAssertTrue(viewModel.items.isEmpty)
    XCTAssertEqual(service.removedIDs, ["one"])
  }

  func testPaginationUsesCurrentCountAsOffset() async {
    let firstPage = (0..<30).map {
      history(id: "\($0)", url: "https://video.test/\($0)")
    }
    let extra = history(id: "extra", url: "https://video.test/extra")
    let service = HistoryStub(pages: [firstPage, [firstPage[0], extra]])
    let viewModel = LiveHistoryViewModel(service: service, watchProgress: LiveWatchProgressStore())

    await viewModel.reload()
    await viewModel.loadMore()

    XCTAssertEqual(service.offsets, [0, 30])
    XCTAssertEqual(viewModel.items.count, 31)
    XCTAssertFalse(viewModel.canLoadMore)
  }

  func testTheServerTotalCountsTheWholeHistoryOnly() async {
    let one = history(id: "one", url: "https://video.test/one")
    let service = HistoryStub(pages: [[one, history(id: "two", url: "https://video.test/two")], [one], [one]])
    service.total = 46
    let viewModel = LiveHistoryViewModel(service: service, watchProgress: LiveWatchProgressStore())
    XCTAssertNil(viewModel.totalCount)

    await viewModel.reload()
    await viewModel.remove(one)
    XCTAssertEqual(viewModel.totalCount, 45)

    viewModel.query = "one"
    service.total = 1
    await viewModel.reload()
    XCTAssertEqual(viewModel.matchCount, 1)
    XCTAssertEqual(viewModel.totalCount, 45)

    viewModel.showEverything()
    XCTAssertEqual(viewModel.query, "")
  }

  func testTheHistoryIsGroupedByDay() throws {
    let today = Date.now, yesterday = try XCTUnwrap(Calendar.current.date(byAdding: .day, value: -1, to: today))
    let items = [(today, "a"), (today, "b"), (yesterday, "c")].map { date, id in
      LiveHistoryItem(id: id, url: id, title: id, watchedAt: Int64(date.timeIntervalSince1970 * 1_000))
    } + [history(id: "d", url: "d")]
    let days = LiveHistoryDay.days(of: items)
    XCTAssertEqual(days.map { $0.items.map(\.id) }, [["a", "b"], ["c"], ["d"]])
    XCTAssertEqual(days.prefix(2).map { $0.title(locale: Locale(identifier: "fr_FR")) }, ["Aujourd’hui", "Hier"])
  }

  private func history(id: String, url: String) -> LiveHistoryItem {
    LiveHistoryItem(id: id, url: url, title: id, duration: 60)
  }
}

private final class HistoryStub: LiveHistoryServiceProtocol {
  var pages: [[LiveHistoryItem]]
  var total: Int?
  private(set) var offsets: [Int] = []
  private(set) var removedIDs: [String] = []

  init(pages: [[LiveHistoryItem]]) {
    self.pages = pages
  }

  func historyPage(
    query: String?,
    from: Int64?,
    to: Int64?,
    limit: Int,
    offset: Int
  ) async throws -> APIList<LiveHistoryItem> {
    APIList(items: try await history(query: query, from: from, to: to, limit: limit, offset: offset), total: total)
  }

  func history(
    query: String?,
    from: Int64?,
    to: Int64?,
    limit: Int,
    offset: Int
  ) async throws -> [LiveHistoryItem] {
    offsets.append(offset)
    return pages.removeFirst()
  }

  func add(
    video: LiveVideoItem,
    progress: Int64
  ) async throws -> LiveHistoryItem {
    throw HistoryStubError.unexpectedCall
  }

  func remove(id: String) async throws {
    removedIDs.append(id)
  }

  func clear() async throws {}
}

private enum HistoryStubError: Error {
  case unexpectedCall
}
