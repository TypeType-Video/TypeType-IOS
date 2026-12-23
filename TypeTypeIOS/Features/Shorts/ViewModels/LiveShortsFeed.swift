import Foundation

@MainActor
final class LiveShortsFeed: ObservableObject {
  enum Cursor: Equatable {
    case recommendations(String)
    case subscriptions(String)
  }

  struct Page {
    let shorts: [LiveVideoItem]
    let next: Cursor?
  }

  typealias Source = (Cursor?) async throws -> Page

  @Published private(set) var shorts: [LiveVideoItem] = []
  @Published private(set) var hidesComments = false
  private(set) var next: Cursor?
  private let settingsService: LiveSettingsServiceProtocol
  private let source: Source
  private var isLoading = false
  private var retryDate: ContinuousClock.Instant?
  private var generation = 0

  init(
    settingsService: LiveSettingsServiceProtocol,
    shorts: [LiveVideoItem] = [],
    next: Cursor? = nil,
    source: @escaping Source
  ) {
    self.settingsService = settingsService
    self.source = source
    self.shorts = shorts
    self.next = next
  }

  func reload() async {
    generation += 1
    let current = generation
    isLoading = true
    let settings = try? await settingsService.settings()
    guard current == generation else { return }
    hidesComments = settings?.hideComments ?? false
    if settings?.hideShorts == true {
      shorts = []
      next = nil
      isLoading = false
      return
    }
    await read(nil, generation: current)
  }

  func loadMoreIfNeeded(after short: LiveVideoItem) async {
    guard let next, !isLoading, mayAskAgain, let index = shorts.firstIndex(where: { $0.id == short.id }),
      index >= shorts.count - Self.lead
    else { return }
    isLoading = true
    await read(next, generation: generation)
  }

  private var mayAskAgain: Bool { retryDate.map { .now >= $0 } ?? true }

  private func read(_ cursor: Cursor?, generation current: Int) async {
    do {
      let page = try await source(cursor)
      guard current == generation else { return }
      let known = cursor == nil ? [] : shorts
      shorts = known + Self.arranged(page.shorts, after: known)
      next = page.next
      retryDate = nil
    } catch {
      guard current == generation else { return }
      if !(error is CancellationError) {
        retryDate = .now + Self.pauseAfterFailure
        AppLogger.network.failure("Loading Shorts", error)
      }
    }
    if current == generation { isLoading = false }
  }

  // The server's flag is missing on some entries: there, the length decides.
  nonisolated static func isShort(_ video: LiveVideoItem) -> Bool {
    !video.isLive && (video.isShortForm || (0...180).contains(video.duration))
  }

  // Only the new page is mixed: what is already on screen must keep its place.
  nonisolated static func arranged(_ page: [LiveVideoItem], after known: [LiveVideoItem]) -> [LiveVideoItem] {
    var seen = Set(known.map(\.id))
    let fresh = page.filter { isShort($0) && seen.insert($0.id).inserted }
    var order: [String] = []
    var byChannel: [String: [LiveVideoItem]] = [:]
    for short in fresh {
      let channel = short.uploaderURL.isEmpty ? short.id : short.uploaderURL
      if byChannel[channel] == nil { order.append(channel) }
      byChannel[channel, default: []].append(short)
    }
    let rounds = byChannel.values.map(\.count).max() ?? 0
    return (0..<rounds).flatMap { round in
      order.compactMap { byChannel[$0].flatMap { $0.indices.contains(round) ? $0[round] : nil } }
    }
  }

  private static let lead = 3
  private static let pauseAfterFailure = Duration.seconds(30)
}
