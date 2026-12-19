import SwiftUI

struct LiveRelatedVideosSection: View, Equatable {
  let playerController: LivePlayerController
  let videos: [LiveVideoItem]
  let autoplayEnabled: Bool
  let deArrowStore: LiveDeArrowStore
  let dependencies: AppDependencies
  let onSelect: (LiveVideoItem) -> Void

  // Same reason as the comments: a player tick redraws the page, not this list.
  static func == (lhs: Self, rhs: Self) -> Bool {
    lhs.autoplayEnabled == rhs.autoplayEnabled
      && lhs.videos.map(\.canonicalID) == rhs.videos.map(\.canonicalID)
  }

  private var autoplayBinding: Binding<Bool> {
    Binding(
      get: { playerController.autoplayEnabled },
      set: { playerController.setAutoplay($0) }
    )
  }

  var body: some View {
    LiveHiddenVideosReader(dependencies.hiddenVideos) { hidden in
      list(hidden.visible(videos))
    }
    .loadsWatchProgress(videos)
  }

  private func list(_ videos: [LiveVideoItem]) -> some View {
    VStack(alignment: .leading, spacing: 14) {
      Toggle("Autoplay", isOn: autoplayBinding)
        .font(.subheadline)
        .accessibilityIdentifier("live.video.upnext.autoplay")

      // A plain stack, like the comments: lazy rows rebuilt above the reader move the whole page.
      VStack(spacing: 14) {
        ForEach(videos) { video in
          LiveRelatedVideoRow(
            video: video,
            deArrowStore: deArrowStore,
            action: { onSelect(video) }
          )
          .liveVideoQuickActions(video: video, dependencies: dependencies)
        }
      }
    }
    .accessibilityIdentifier("live.player.related")
  }
}

private struct LiveRelatedVideoRow: View {
  let video: LiveVideoItem
  let deArrowStore: LiveDeArrowStore
  let action: () -> Void
  @EnvironmentObject private var watchProgress: LiveWatchProgressStore

  var body: some View {
    LiveCompactVideoRow(
      video: video,
      details: [
        video.uploaderName,
        [LiveVideoMetadataFormatter.audience(video), LiveVideoMetadataFormatter.publication(video)]
          .filter { !$0.isEmpty }
          .joined(separator: " · "),
      ],
      progress: watchProgress.fraction(forVideoID: video.canonicalID),
      deArrowStore: deArrowStore,
      action: action
    )
  }
}
