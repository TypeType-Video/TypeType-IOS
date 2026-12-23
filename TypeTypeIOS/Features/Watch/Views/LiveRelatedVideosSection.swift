import SwiftUI

struct LiveRelatedVideosSection: View, Equatable {
  let videos: [LiveVideoItem]
  let deArrowStore: LiveDeArrowStore
  let dependencies: AppDependencies
  let onSelect: (LiveVideoItem) -> Void

  // Same reason as the comments: a player tick redraws the page, not this list.
  static func == (lhs: Self, rhs: Self) -> Bool {
    lhs.videos.map(\.canonicalID) == rhs.videos.map(\.canonicalID)
  }

  var body: some View {
    LiveHiddenVideosReader(dependencies.hiddenVideos) { hidden in
      // A plain stack, like the comments: lazy rows rebuilt above the reader move the whole page.
      VStack(spacing: LiveSpace.small) {
        ForEach(hidden.visible(videos)) { video in
          LiveVideoCard(video: video, format: .row, deArrowStore: deArrowStore, action: { onSelect(video) })
            .liveVideoQuickActions(video: video, dependencies: dependencies)
        }
      }
      .accessibilityIdentifier("live.player.related")
    }
    .loadsWatchProgress(videos)
  }
}
