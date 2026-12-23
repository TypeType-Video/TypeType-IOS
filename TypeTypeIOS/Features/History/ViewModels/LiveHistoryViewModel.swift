import Foundation

@MainActor
final class LiveHistoryViewModel: ObservableObject {
  enum State: Equatable {
    case idle
    case loading
    case loaded
    case failed(String)
  }

  @Published var query = ""
  @Published private(set) var filter = LiveHistoryFilter.all
  @Published private(set) var state = State.idle
  @Published private(set) var items: [LiveHistoryItem] = []
  @Published private(set) var isLoadingMore = false
  @Published private(set) var moreFailed = false
  @Published private(set) var canLoadMore = false
  @Published private(set) var errorMessage: String?
  // How many plays answer the search on screen, and how many the whole history holds, when the server says it.
  @Published private(set) var matchCount: Int?
  @Published private(set) var totalCount: Int?

  private let service: LiveHistoryServiceProtocol
  private let pageSize = 20
  private var queryTask: Task<Void, Never>?
  // Raw count: the display collapses duplicates, so pagination must never advance by the visible count.
  private var fetchedCount = 0

  private let watchProgress: LiveWatchProgressStore

  init(service: LiveHistoryServiceProtocol, watchProgress: LiveWatchProgressStore) {
    self.service = service
    self.watchProgress = watchProgress
  }

  deinit {
    queryTask?.cancel()
  }

  func prepare() async {
    guard state == .idle else { return }
    await reload()
  }

  func setFilter(_ filter: LiveHistoryFilter) {
    self.filter = filter
    queryTask?.cancel()
    queryTask = Task { await reload() }
  }

  func showEverything() {
    guard filter != .all || !query.isEmpty else { return }
    query = ""
    setFilter(.all)
  }

  func queryDidChange() {
    queryTask?.cancel()
    queryTask = Task {
      do {
        try await Task.sleep(for: .milliseconds(300))
        await reload()
      } catch {
        return
      }
    }
  }

  func reload() async {
    state = .loading
    do {
      let searches = filter != .all || !query.isEmpty
      let answer = try await request(offset: 0)
      try Task.checkCancellation()
      let page = answer.items
      matchCount = answer.total
      if !searches { totalCount = answer.total }
      watchProgress.seed(fromHistory: page)
      fetchedCount = page.count
      items = collapsedToLatest(page)
      canLoadMore = page.count >= pageSize
      moreFailed = false
      state = .loaded
    } catch is CancellationError {
      return
    } catch {
      state = .failed(message(for: error))
    }
  }

  func loadMore(retrying: Bool = false) async {
    guard canLoadMore, !isLoadingMore, retrying || !moreFailed else { return }
    isLoadingMore = true
    moreFailed = false
    defer { isLoadingMore = false }
    do {
      let page = try await request(offset: fetchedCount).items
      watchProgress.seed(fromHistory: page)
      fetchedCount += page.count
      items = collapsedToLatest(items + page)
      canLoadMore = page.count >= pageSize
    } catch is CancellationError {
      return
    } catch {
      moreFailed = true
    }
  }

  func remove(_ item: LiveHistoryItem) async {
    do {
      try await service.remove(id: item.id)
      items.removeAll { $0.id == item.id }
      matchCount = matchCount.map { max($0 - 1, 0) }
      totalCount = totalCount.map { max($0 - 1, 0) }
    } catch {
      errorMessage = message(for: error)
    }
  }

  func clear() async {
    do {
      try await service.clear()
      items.removeAll()
      matchCount = matchCount.map { _ in 0 }
      totalCount = totalCount.map { _ in 0 }
      canLoadMore = false
      state = .loaded
    } catch {
      errorMessage = message(for: error)
    }
  }

  func dismissError() {
    errorMessage = nil
  }

  private func request(offset: Int) async throws -> APIList<LiveHistoryItem> {
    let range = filter.range()
    return try await service.historyPage(
      query: query.trimmingCharacters(in: .whitespacesAndNewlines)
        .nilIfEmpty,
      from: range?.from,
      to: range?.to,
      limit: pageSize,
      offset: offset
    )
  }

  private func collapsedToLatest(
    _ candidates: [LiveHistoryItem]
  ) -> [LiveHistoryItem] {
    var best: [String: LiveHistoryItem] = [:]
    for item in candidates {
      if let existing = best[item.url], existing.watchedAt >= item.watchedAt {
        continue
      }
      best[item.url] = item
    }
    return candidates
      .compactMap { best[$0.url] }
      .enumerated()
      .filter { index, item in
        candidates.firstIndex { $0.url == item.url } == index
      }
      .map(\.element)
  }

  private func message(for error: Error) -> String {
    (error as? LocalizedError)?.errorDescription
      ?? String(localized: "History could not be updated.")
  }
}

private extension String {
  var nilIfEmpty: String? {
    isEmpty ? nil : self
  }
}
