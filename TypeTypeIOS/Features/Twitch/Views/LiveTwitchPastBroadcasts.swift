import SwiftUI

struct LiveTwitchPastBroadcasts: View {
  @ObservedObject var list: LiveTwitchPagedList<LiveTwitchVideo>
  // The newest one stands first, as large as the picture it replaces.
  var leadsWithNewest = false
  @Environment(\.liveTwitchPlay) private var play

  var body: some View {
    LiveTwitchPagedContent(list: list, empty: "No past broadcasts.", identifier: "live.twitch.videos.more") { items in
      LazyVStack(alignment: .leading, spacing: LiveSpace.regular) {
        if leadsWithNewest, let newest = items.first {
          Text("Last broadcast").livePageSectionTitle()
          card(newest, isLarge: true)
          if items.count > 1 { Text("Past broadcasts").livePageSectionTitle() }
        }
        ForEach(leadsWithNewest ? Array(items.dropFirst()) : items) { card($0) }
      }
    }
    .task { await list.prepare() }
  }

  private func card(_ video: LiveTwitchVideo, isLarge: Bool = false) -> some View {
    LiveTwitchVideoCard(
      title: video.title,
      previewURL: video.previewURL,
      duration: video.lengthSeconds,
      detail: LiveTwitchFormat.videoDetail(views: video.views, created: video.createdAt),
      isLarge: isLarge,
      action: { play(LiveTwitchPlayback.item(video: video)) }
    )
  }
}

// Under a channel that is not live: what it broadcast before.
struct LiveTwitchOffAir: View {
  @StateObject private var videos: LiveTwitchPagedList<LiveTwitchVideo>

  init(login: String, service: LiveTwitchServiceProtocol) {
    _videos = StateObject(wrappedValue: LiveTwitchPagedList { try await service.channelVideos(login: login, after: $0) })
  }

  var body: some View {
    LiveTwitchPastBroadcasts(list: videos, leadsWithNewest: true)
      .padding(.horizontal, LiveSpace.regular)
      .padding(.vertical, LiveSpace.tight)
  }
}
