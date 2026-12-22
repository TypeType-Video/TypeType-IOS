import SwiftUI

struct LiveVideoMetadataContentView: View {
  let video: LiveVideoItem
  let dependencies: AppDependencies
  @ObservedObject var deArrowStore: LiveDeArrowStore
  @ObservedObject var playerController: LivePlayerController
  @ObservedObject var playbackCoordinator: LivePlaybackCoordinator
  @StateObject var channelMetadataViewModel:
    LiveVideoChannelMetadataViewModel
  @Environment(\.verticalSizeClass) var verticalSizeClass
  @Environment(\.horizontalSizeClass) var horizontalSizeClass
  @State var selectedChannelURL: String?
  @State var selectedPublicPlaylist: LivePlaylistResult?
  @State var selectedTwitchLink: LiveTwitchLink?
  @State var pendingExternalURL: URL?
  @AppStorage("typetype.player.cinema-mode")
  private var cinemaMode = true
  @State private var isScrolled = false

  init(
    video: LiveVideoItem,
    dependencies: AppDependencies,
    playerController: LivePlayerController
  ) {
    self.video = video
    self.dependencies = dependencies
    deArrowStore = dependencies.deArrowStore
    self.playerController = playerController
    playbackCoordinator = dependencies.playbackCoordinator
    _channelMetadataViewModel = StateObject(
      wrappedValue: LiveVideoChannelMetadataViewModel(
        service: dependencies.channelService
      )
    )
  }

  // No negative inset: nothing around the player has a margin to cancel.
  private var playerInset: CGFloat {
    showsFullscreenLayout || cinemaMode ? 0 : 16
  }

  // The Twitch page keeps its own 16:9 placeholder, so only the video page follows the picture.
  private var playerAspectRatio: CGFloat {
    guard resolvedVideo.twitchLink == nil else { return LivePlayerPageAspect.standard }
    return LivePlayerPageAspect.fitted(playerController.pageAspectRatio, wide: horizontalSizeClass == .regular)
  }

  private var showsFullscreenLayout: Bool {
    playerController.showsFullscreenLayout(verticalSizeClass: verticalSizeClass)
  }

  var body: some View {
    ScrollViewReader { proxy in
    if resolvedVideo.twitchLink != nil {
      twitchPage
    } else {
    VStack(spacing: 0) {
      Color.clear
        .aspectRatio(playerAspectRatio, contentMode: .fit)
        .padding(.horizontal, playerInset)
        // Without it the scroll view takes half the height and the player covers the title.
        .layoutPriority(1)

      ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        LiveVideoMetadataHeader(
          video: resolvedVideo,
          title: playerController.stream?.title ?? branding.title,
          description: playbackDescription,
          dislikeCount: playerController.stream?.dislikeCount ?? -1,
          onSeekTimestamp: playerController.seek,
          onOpenURL: routeLink
        )

        LiveVideoChannelRow(
          video: resolvedVideo,
          allowsSubscription: hasPersistentAccount && resolvedVideo.twitchLink == nil,
          service: dependencies.subscriptionsService,
          subscriberCount: subscriberCount,
          onChannel: openChannel
        )
        .id(resolvedVideo.uploaderURL)

        LiveVideoLibraryActionsView(
          video: resolvedVideo,
          likeCount: playerController.stream?.likeCount ?? -1,
          dependencies: dependencies
        )
        .id(libraryActionsIdentity)

        watchSections
      }
      .padding(16)
      .background(
        GeometryReader { proxy in
          Color.clear.preference(
            key: LiveWatchScrollOffsetKey.self,
            value: proxy.frame(in: .named("watchScroll")).minY
          )
        }
      )
    }
    .coordinateSpace(name: "watchScroll")
      .liveScrolledState { scrolled in
        isScrolled = scrolled
      }
    .navigationTitle("Video")
    .navigationBarTitleDisplayMode(.inline)
    .watchNavigation(self)
    }
    // Behind the player placeholder and the top of the scroll view alike.
    .background(alignment: .top) {
      if !showsFullscreenLayout, let posterURL {
        LiveWatchAmbientLight(posterURL: posterURL, aspectRatio: playerAspectRatio)
      }
    }
    }
    }
    .overlay(alignment: .top) {
      LivePlayerView(
        controller: playerController,
        coordinator: playbackCoordinator,
        dependencies: dependencies,
        posterURL: posterURL,
        cinemaMode: $cinemaMode,
        isScrolled: isScrolled,
        aspectRatio: playerAspectRatio,
        onOpenLink: routeLink
      )
      .padding(.horizontal, playerInset)
      .padding(.trailing, twitchChatInset)
    }
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) { LivePlayerQualityMenu(controller: playerController) }
    }
    .toolbar(showsFullscreenLayout ? .hidden : .automatic, for: .navigationBar)
    .statusBarHidden(showsFullscreenLayout)
    .persistentSystemOverlays(showsFullscreenLayout ? .hidden : .automatic)
    .liveStartupProbe(playerController.lastStartupMilliseconds)
    .environment(\.liveWatchExtrasEnabled, playerController.extrasReleased)
    .task(id: "\(libraryActionsIdentity)|\(playerController.extrasReleased)") {
      guard playerController.extrasReleased else { return }
      await deArrowStore.prepare(resolvedVideo)
    }
    .task(id: "\(channelMetadataIdentity)|\(playerController.extrasReleased)") {
      guard playerController.extrasReleased else { return }
      await channelMetadataViewModel.load(
        channelURL: resolvedVideo.uploaderURL,
        streamSubscriberCount:
          playerController.stream?.uploaderSubscriberCount
      )
    }
    .onAppear(perform: restoreInlinePlayback)
    .background(LiveThemeBackground().ignoresSafeArea())
    .onDisappear(perform: leavePage)
  }
}
