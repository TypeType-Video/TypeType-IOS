import SwiftUI

extension LiveWatchPage {
  @ViewBuilder var sections: some View {
    if geometry.sideColumn == 0 { LivePlaybackQueueView(coordinator: dependencies.playbackCoordinator, deArrowStore: dependencies.deArrowStore) }

    if controller.stream?.isLive == true, LiveChatSupport.supports(videoURL: item.url) {
      LiveChatSectionView(videoURL: item.url, service: dependencies.liveChatService).id(item.url)
    }

    if offersComments {
      if geometry.sideColumn > 0 {
        Text("Comments").livePageSectionTitle().padding(.top, LiveSpace.small)
        commentList
      } else {
        LiveCommentTeaser(session: comments, isShort: geometry.size.height < 700) { panel = .comments }
      }
    }

    if geometry.sideColumn == 0 { following }
  }

  @ViewBuilder var following: some View {
    if offersUpNext {
      LiveWatchUpNextHeader(controller: controller)
      upNext
    } else if hasFailed {
      let others = channel.videos.filter { $0.canonicalID != video.canonicalID }
      if !others.isEmpty {
        Text("More from this channel").livePageSectionTitle().padding(.top, LiveSpace.small)
        list(others)
      }
    }
  }

  var offersUpNext: Bool {
    !controller.isOfflineContent && !controller.settings.hideRelatedVideos && !(relatedVideos.isEmpty && (relatedAnswersOnce || hasFailed))
  }

  var offersComments: Bool {
    !controller.isOfflineContent && !controller.supportsBulletComments && !hasFailed
  }

  private var relatedVideos: [LiveVideoItem] { controller.stream?.relatedStreams ?? [] }

  // The stream arrives with an empty relatedStreams before the real list: empty means still loading.
  // A plugin answers once, so an empty list there is final.
  private var relatedAnswersOnce: Bool {
    controller.stream != nil && VideoService.hosting(item.url) == nil
  }

  @ViewBuilder var upNext: some View {
    if relatedVideos.isEmpty {
      LiveWatchSectionPlaceholder()
    } else {
      list(relatedVideos)
    }
  }

  private func list(_ videos: [LiveVideoItem]) -> some View {
    LiveRelatedVideosSection(
      videos: videos.hidingShorts(controller.settings.hideShorts),
      deArrowStore: deArrowStore,
      dependencies: dependencies,
      onSelect: { dependencies.playbackCoordinator.open($0) }
    )
    .equatable()
  }

  var commentList: some View {
    LiveCommentsSectionView(
      session: comments,
      onChannel: { url in
        // A page opened from the sheet would wait behind it.
        panel = nil
        dependencies.openChannel(url)
      },
      onSeekTimestamp: controller.seek,
      onOpenURL: { url in dependencies.linkRouter.open(url) { panel = nil } }
    )
    .equatable()
  }
}
