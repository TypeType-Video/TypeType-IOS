import Foundation

// The recordings started and left before their end. The history cannot be asked for Twitch alone, and Twitch deletes a
// recording after two months at most: the latest entries of that time are enough.
@MainActor
final class LiveTwitchUnfinishedModel: ObservableObject {
  static let limit = 200
  static let lifetime: TimeInterval = 60 * 24 * 3600

  @Published private(set) var items: [LiveHistoryItem] = []

  func load(_ history: LiveHistoryServiceProtocol, thresholdPercent: Int, now: Date = .now) async {
    let from = Int64(now.addingTimeInterval(-Self.lifetime).timeIntervalSince1970 * 1_000)
    do {
      let seen = try await history.history(query: nil, from: from, to: nil, limit: Self.limit, offset: 0)
      items = Self.unfinished(in: seen, thresholdPercent: thresholdPercent)
    } catch {
      AppLogger.network.failure("Loading the unfinished recordings", error)
    }
  }

  // Newest first: only the last viewing of a recording counts.
  nonisolated static func unfinished(in history: [LiveHistoryItem], thresholdPercent: Int) -> [LiveHistoryItem] {
    var seen: Set<String> = []
    return history.filter { item in
      guard case .video = item.video.twitchLink, seen.insert(item.url).inserted else { return false }
      return item.progress > 0 && item.duration > 0 && !item.hiddenFromContinue
        && !LiveWatchedRule.isWatched(
          position: TimeInterval(item.progress), duration: TimeInterval(item.duration), thresholdPercent: thresholdPercent
        )
    }
  }
}
