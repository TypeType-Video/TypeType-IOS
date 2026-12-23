import SwiftUI

// Everything around the picture. The player itself lies on the stage, above the space left for it here.
struct LiveWatchPage: View {
  let video: LiveVideoItem
  let dependencies: AppDependencies
  @ObservedObject var controller: LivePlayerController
  @ObservedObject var deArrowStore: LiveDeArrowStore
  let geometry: LiveStageGeometry
  let light: LiveWatchLight
  let scrub: LiveScrub
  @StateObject var channel: LiveVideoChannelMetadataViewModel
  @StateObject var comments: LiveCommentsSession
  @State var panel: LiveWatchPanel?
  @State var showsScenes = false
  @Environment(\.dynamicTypeSize) var dynamicTypeSize

  init(
    video: LiveVideoItem, dependencies: AppDependencies, controller: LivePlayerController, geometry: LiveStageGeometry,
    light: LiveWatchLight, scrub: LiveScrub
  ) {
    self.video = video
    self.dependencies = dependencies
    self.controller = controller
    self.geometry = geometry
    self.light = light
    self.scrub = scrub
    deArrowStore = dependencies.deArrowStore
    _channel = StateObject(wrappedValue: LiveVideoChannelMetadataViewModel(service: dependencies.channelService))
    _comments = StateObject(wrappedValue: LiveCommentsSession(videoURL: video.url, dependencies: dependencies))
  }

  var body: some View {
    Group {
      if item.twitchLink != nil {
        twitch
      } else {
        HStack(alignment: .top, spacing: 0) {
          main
          if geometry.sideColumn > 0 { side.frame(width: geometry.sideColumn) }
        }
      }
    }
    .modifier(LiveWatchPanels(page: self))
    .modifier(LiveExternalLinks(
      router: dependencies.linkRouter, isInFront: panel == nil && dependencies.playbackCoordinator.presentation == .expanded
    ))
    .task(id: "\(item.canonicalID)|\(item.title)|\(controller.extrasReleased)") {
      guard controller.extrasReleased else { return }
      await deArrowStore.prepare(item)
    }
    .task(id: "\(item.uploaderURL)|\(controller.extrasReleased)") {
      guard controller.extrasReleased else { return }
      await channel.load(channelURL: item.uploaderURL, streamSubscriberCount: controller.stream?.uploaderSubscriberCount)
    }
    .onDisappear { controller.flushHistory() }
  }

  private var main: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: LiveSpace.small) {
        identity
        sections
      }
      .padding(.horizontal, LiveSpace.regular)
      .padding(.top, LiveSpace.tight)
      .padding(.bottom, geometry.bottom + LiveSpace.wide)
    }
    .safeAreaInset(edge: .top, spacing: 0) { foot }
    .padding(.top, geometry.pageVideo.maxY)
    .onChange(of: controller.displayedChapters.isEmpty) { _, none in if none { showsScenes = false } }
  }

  // The bar stays with the picture; the page slides behind it.
  @ViewBuilder private var foot: some View {
    VStack(spacing: 0) {
      if controller.drawsOwnPlayer, !hasFailed {
        LiveWatchBar(controller: controller, scrub: scrub, showsScenes: $showsScenes, onLiveRewind: rewind)
      }
      if showsScenes {
        LiveScenesStrip(controller: controller)
          .padding(.bottom, LiveSpace.small)
          .transition(.opacity.combined(with: .offset(y: -LiveSpace.wide)))
      }
    }
    .frame(maxWidth: .infinity, minHeight: LiveSpace.tight)
    .background(alignment: .top) { LiveRoomFoot(light: light, videoFrame: geometry.pageVideo, isSplit: geometry.sideColumn > 0) }
  }

  @ViewBuilder var identity: some View {
    if !(hasFailed && title.isEmpty) { knownIdentity }
  }

  @ViewBuilder private var knownIdentity: some View {
    LiveWatchHeader(video: item, title: title, hasDescription: !hasFailed) { panel = .description }
    LiveVideoChannelRow(
      video: item,
      allowsSubscription: dependencies.hasPersistentAccount,
      service: dependencies.subscriptionsService,
      subscriberCount: subscriberCount,
      onChannel: { dependencies.linkRouter.openChannel(item.uploaderURL) }
    )
    .id(item.uploaderURL)
    LiveWatchActions(video: item, likeCount: controller.stream?.likeCount ?? -1, dependencies: dependencies)
      .id("\(item.canonicalID)|\(item.title)")
  }

  func rewind(_ archive: LiveTwitchArchive, to position: TimeInterval) {
    Task { [controller, dependencies] in
      dependencies.playbackCoordinator.open(await controller.prepareTwitchRewind(archive, to: position))
    }
  }

  // The list of what comes next keeps its place at the side while the page scrolls.
  private var side: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: LiveSpace.regular) {
        LivePlaybackQueueView(coordinator: dependencies.playbackCoordinator, deArrowStore: dependencies.deArrowStore)
        following
      }
      .padding(LiveSpace.regular)
      .padding(.bottom, geometry.bottom)
    }
    .padding(.top, geometry.top)
  }

  private var twitch: some View {
    LiveTwitchWatchPage(
      controller: controller,
      video: item,
      dependencies: dependencies,
      signedIn: dependencies.hasPersistentAccount,
      wide: geometry.sideColumn > 0,
      videoSpace: geometry.pageVideo.maxY,
      scrub: scrub,
      showsScenes: $showsScenes,
      onRewind: rewind,
      onChannel: {
        guard let link = URL(string: item.uploaderURL).flatMap(LiveTwitchLink.target(for:)) ?? item.twitchLink else { return }
        dependencies.linkRouter.show(.twitch(link))
      },
      onOpenURL: { dependencies.linkRouter.open($0) }
    )
    .padding(.bottom, geometry.bottom)
  }
}
