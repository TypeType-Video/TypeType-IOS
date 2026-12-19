import XCTest
@testable import TypeTypeIOS

final class LiveRecentChannelTests: XCTestCase {
  private let now = Date(timeIntervalSince1970: 1_800_000_000)

  func testEachChannelShowsOnceWithItsLiveFirst() {
    let channels = channels([video("1", "a", hoursAgo: 2), video("2", "b", hoursAgo: 3), video("3", "a", hoursAgo: 90), video("4", "c", live: true)])
    XCTAssertEqual(channels.map(\.name), ["c", "a", "b"])
    XCTAssertEqual(channels.map(\.ring), [.live, .new, .new])
  }

  func testAnOldOrStartedVideoIsNotNew() {
    XCTAssertEqual(channels([video("1", "a", hoursAgo: 30)]).map(\.ring), [.none])
    XCTAssertEqual(channels([video("1", "a", hoursAgo: 1)], started: ["1"]).map(\.ring), [.none])
  }

  func testTheAvatarCanComeFromTheSubscription() {
    let subscription = LiveSubscription(channelURL: url("a"), name: "a", avatarURL: "https://img.test/a", subscribedAt: 0)
    let found = LiveRecentChannel.channels(
      in: [video("1", "a", hoursAgo: 1)], subscriptions: [subscription], now: now, isStarted: { _ in false }
    )
    XCTAssertEqual(found.first?.avatar, URL(string: "https://img.test/a"))
  }

  private func channels(_ videos: [LiveVideoItem], started: Set<String> = []) -> [LiveRecentChannel] {
    LiveRecentChannel.channels(in: videos, subscriptions: [], now: now) { started.contains($0.id) }
  }

  private func url(_ channel: String) -> String { "https://www.youtube.com/channel/\(channel)" }

  private func video(_ id: String, _ channel: String, hoursAgo: Double = 0, live: Bool = false) -> LiveVideoItem {
    let date = Int64((now.timeIntervalSince1970 - hoursAgo * 3_600) * 1_000)
    return LiveVideoItem(
      id: id, title: id, url: "https://www.youtube.com/watch?v=\(id)", thumbnailURL: "", uploaderName: channel,
      uploaderURL: url(channel), uploaderAvatarURL: "", duration: 60, viewCount: 1, uploadDate: "", uploaded: date,
      streamType: "video", isShortFormContent: false, uploaderVerified: false, shortDescription: nil, publishedAt: date,
      isLive: live, isPostLive: false, isLiveContent: live, requiresMembership: false
    )
  }
}
