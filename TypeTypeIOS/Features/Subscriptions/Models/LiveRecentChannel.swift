import Foundation

// Read from the videos already in the feed: nothing is asked to the server for it.
struct LiveRecentChannel: Equatable, Identifiable {
  let id: String
  let channelURL: String
  let name: String
  var avatar: URL?
  var ring: LiveChannelRing

  static let limit = 20
  static let newFor: TimeInterval = 24 * 60 * 60

  static func channels(
    in videos: [LiveVideoItem],
    subscriptions: [LiveSubscription],
    now: Date = .now,
    isStarted: (LiveVideoItem) -> Bool
  ) -> [LiveRecentChannel] {
    var found: [LiveRecentChannel] = []
    var places: [String: Int] = [:]
    for video in videos where !video.uploaderURL.isEmpty {
      let id = LiveChannelURLCanonicalizer.identity(video.uploaderURL)
      let ring = ring(for: video, now: now, isStarted: isStarted)
      if let place = places[id] {
        found[place].avatar = found[place].avatar ?? video.uploaderAvatar
        if ring == .live || found[place].ring == .none { found[place].ring = ring }
      } else {
        places[id] = found.count
        found.append(LiveRecentChannel(
          id: id, channelURL: video.uploaderURL, name: video.uploaderName, avatar: video.uploaderAvatar, ring: ring
        ))
      }
    }
    for subscription in subscriptions {
      guard let place = places[LiveChannelURLCanonicalizer.identity(subscription.channelURL)],
        found[place].avatar == nil
      else { continue }
      found[place].avatar = URL(string: subscription.avatarURL)
    }
    return Array((found.filter { $0.ring == .live } + found.filter { $0.ring != .live }).prefix(limit))
  }

  private static func ring(for video: LiveVideoItem, now: Date, isStarted: (LiveVideoItem) -> Bool) -> LiveChannelRing {
    if video.isLive { return .live }
    guard let date = video.publicationDate, now.timeIntervalSince(date) < newFor, !isStarted(video) else { return .none }
    return .new
  }
}
