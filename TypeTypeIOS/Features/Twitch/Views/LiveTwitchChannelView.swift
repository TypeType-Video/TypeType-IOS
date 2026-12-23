import SwiftUI

struct LiveTwitchChannelView: View {
  enum Section: String, Hashable {
    case videos, clips
  }

  let login: String
  @StateObject private var model: LiveTwitchChannelViewModel
  @StateObject private var videos: LiveTwitchPagedList<LiveTwitchVideo>
  @StateObject private var clips: LiveTwitchPagedList<LiveTwitchClip>
  @StateObject private var follow = LiveTwitchFollowModel()
  @StateObject private var alerts = LiveTwitchLiveAlertsModel()
  @State private var section = Section.videos
  @State private var isPastHeader = false
  @Environment(\.liveTwitchAccount) private var account
  @Environment(\.liveTwitchPlay) private var play

  init(login: String, service: LiveTwitchServiceProtocol) {
    self.login = login
    _model = StateObject(wrappedValue: LiveTwitchChannelViewModel(login: login, service: service))
    _videos = StateObject(wrappedValue: LiveTwitchPagedList { try await service.channelVideos(login: login, after: $0) })
    _clips = StateObject(wrappedValue: LiveTwitchPagedList { try await service.channelClips(login: login, after: $0) })
  }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: LiveSpace.regular) {
        switch model.state {
        case .loading:
          TypeTypeSkeletonList(layout: .rows, count: 5, scrolls: false).padding(.top, LiveSpace.regular)
        case let .failed(message):
          LiveTwitchMessage(text: Text(message)) {
            Task { await model.load() }
          }
        case .notFound:
          LiveTwitchMessage(text: Text("This channel could not be found."), retry: nil)
        case let .loaded(channel):
          if let failure = model.refreshFailure { LiveTwitchRefreshFailure(message: failure) }
          if let live = channel.live { LiveTwitchChannelLive(stream: live) }
          LiveTwitchChannelHeader(channel: channel, follow: follow, alerts: alerts)
            .onGeometryChange(for: Bool.self) {
              $0.frame(in: .scrollView(axis: .vertical)).maxY < LiveTarget.minimum
            } action: { isPastHeader = $0 }
          if let tags = channel.live?.tags, !tags.isEmpty { LiveTwitchChannelTags(tags: tags) }
          sections
        }
      }
      .padding(.horizontal, LiveSpace.regular)
      .padding(.bottom, LiveSpace.wide)
    }
    .background(LiveThemeBackground().ignoresSafeArea())
    .liveAlbumBar(model.title ?? login, showsTitle: isPastHeader)
    .refreshable { await reload() }
    .task { await model.load() }
    .task { await loadFollow() }
    .accessibilityIdentifier("live.twitch.channel")
  }

  private var sections: some View {
    VStack(alignment: .leading, spacing: LiveSpace.small) {
      LiveTextTabs(
        values: [Section.videos, .clips], selection: section, title: { $0 == .videos ? "Past broadcasts" : "Clips" },
        identifier: { "live.twitch.channel.tab.\($0.rawValue)" }
      ) { section = $0 }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Channel sections")
        .liveSticksToTop(gutter: LiveSpace.regular)
        .zIndex(1)
      switch section {
      case .videos:
        LiveTwitchPastBroadcasts(list: videos)
      case .clips:
        LiveTwitchPagedContent(list: clips, empty: "No clips.", identifier: "live.twitch.clips.more") { items in
          LazyVStack(spacing: LiveSpace.regular) {
            ForEach(items) { clip in
              LiveTwitchVideoCard(
                title: clip.title,
                previewURL: clip.thumbnailURL,
                duration: Int(clip.durationSeconds.rounded()),
                detail: LiveTwitchFormat.videoDetail(views: clip.views, created: clip.createdAt),
                action: { play(LiveTwitchPlayback.item(clip: clip)) }
              )
            }
          }
        }
        .task { await clips.prepare() }
      }
    }
  }

  private func reload() async {
    async let channel: Void = model.load()
    async let following: Void = loadFollow()
    async let list: Void = reloadSection()
    _ = await (channel, following, list)
  }

  private func reloadSection() async {
    switch section {
    case .videos: await videos.reload()
    case .clips: await clips.reload()
    }
  }

  private func loadFollow() async {
    guard let account else { return }
    await follow.load(login: login, account: account)
    await alerts.load(account)
  }
}
