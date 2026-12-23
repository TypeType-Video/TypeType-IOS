import SwiftUI

extension LiveVideoQuickActionsModifier {
  // Often used first, rare ones below, and what removes something last.
  @ViewBuilder
  var quickActions: some View {
    LiveVideoMenuHeader(video: viewModel.video, branding: branding)
    LiveVideoMenuTiles(
      isInWatchLater: viewModel.isInWatchLater,
      onWatchLater: { Task { await viewModel.toggleWatchLater() } },
      onPlaylist: { presentsPlaylists = true },
      onDownload: { presentsDownload = true },
      onShare: canShare ? { presentsShareChoice = true } : nil
    )

    if playbackCoordinator.hasActivePlayback,
      playbackCoordinator.currentVideo?.url != viewModel.video.url {
      playbackQueueActions
    }

    LivePlayOnTVButton(video: viewModel.video) { presentsTVs = true }

    Button {
      Task { await viewModel.toggleWatched() }
    } label: {
      Label(
        viewModel.isWatched ? "Mark as unwatched" : "Mark as watched",
        systemImage: viewModel.isWatched
          ? "eye.slash"
          : "checkmark.circle"
      )
    }

    if let onOpenChannel, !viewModel.video.uploaderURL.isEmpty {
      Button(action: onOpenChannel) {
        Label("Open channel", systemImage: "person.crop.circle")
      }
    }

    Divider().padding(.vertical, LiveSpace.hair)
    if let onNotInterested {
      Button(action: onNotInterested) {
        Label("Not interested", systemImage: "minus.circle")
      }
      .accessibilityHint("Removes this video from your recommendations")
    }
    if let removal {
      Button(role: removal.role, action: removal.action) {
        Label(removal.title, systemImage: removal.systemImage)
      }
    }
    blockingActions
  }

  // The sheet tears down its content on tap: the dialog and share sheet live on the modifier body.
  private var canShare: Bool {
    LiveShareURLBuilder.video(
      serverURL: dependencies.serverStore.selectedServer()?.baseURL,
      sourceURL: viewModel.video.url
    ) != nil
  }

  @ViewBuilder
  private var playbackQueueActions: some View {
    Button {
      presentQueueResult(
        playbackCoordinator.enqueue(
          viewModel.video,
          playNext: true
        )
      )
    } label: {
      Label("Play next", systemImage: "text.insert")
    }

    if playbackCoordinator.isQueued(viewModel.video) {
      Button {
        playbackCoordinator.remove(viewModel.video)
        viewModel.presentMessage(String(localized: "Removed from playback queue"))
      } label: {
        Label(
          "Remove from queue",
          systemImage: "text.badge.minus"
        )
      }
    } else {
      Button {
        presentQueueResult(
          playbackCoordinator.enqueue(
            viewModel.video,
            playNext: false
          )
        )
      } label: {
        Label("Add to queue", systemImage: "text.badge.plus")
      }
    }
  }

  @ViewBuilder
  private var blockingActions: some View {
    Button(role: .destructive) {
      Task { await viewModel.blockVideo() }
    } label: {
      Label("Block video", systemImage: "hand.raised.slash")
    }

    if !viewModel.video.uploaderURL.isEmpty {
      Button(role: .destructive) {
        Task { await viewModel.blockChannel() }
      } label: {
        Label(
          "Block channel",
          systemImage: "person.crop.circle.badge.xmark"
        )
      }
    }
  }
}
