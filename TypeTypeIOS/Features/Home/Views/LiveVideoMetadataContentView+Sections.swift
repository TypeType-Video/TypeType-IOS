import SwiftUI

extension LiveVideoMetadataContentView {
  @ViewBuilder
  var watchSections: some View {
    LivePlaybackQueueView(coordinator: playbackCoordinator)

    if playerController.stream?.isLive == true, LiveChatSupport.supports(videoURL: resolvedVideo.url) {
      LiveChatSectionView(videoURL: resolvedVideo.url, service: dependencies.liveChatService)
        .id(resolvedVideo.url)
    }

    LiveWatchTabsView(
      tabs: watchTabs,
      videoURL: resolvedVideo.url,
      controller: playerController,
      dependencies: dependencies,
      onChannel: { selectedChannelURL = $0 },
      onOpenURL: routeLink
    ) {
      upNext
    }
    .id(resolvedVideo.url)
  }

  private var watchTabs: [LiveWatchTab] {
    let online = !playerController.isOfflineContent
    return LiveWatchTab.available(
      upNext: online && !playerController.settings.hideRelatedVideos && !(relatedVideos.isEmpty && relatedAnswersOnce),
      comments: online && !playerController.supportsBulletComments,
      chapters: !playerController.displayedChapters.isEmpty
    )
  }

  private var relatedVideos: [LiveVideoItem] {
    playerController.stream?.relatedStreams ?? []
  }

  // The stream arrives with an empty relatedStreams before the real list: empty means still loading.
  // A plugin answers once, so an empty list there is final.
  private var relatedAnswersOnce: Bool {
    playerController.stream != nil && VideoService.hosting(resolvedVideo.url) == nil
  }

  @ViewBuilder
  private var upNext: some View {
    if relatedVideos.isEmpty {
      LiveWatchSectionPlaceholder()
    } else {
      LiveRelatedVideosSection(
        playerController: playerController,
        videos: relatedVideos.hidingShorts(playerController.settings.hideShorts),
        autoplayEnabled: playerController.autoplayEnabled,
        deArrowStore: deArrowStore,
        dependencies: dependencies,
        onSelect: { playbackCoordinator.open($0) }
      )
      .equatable()
    }
  }
}
