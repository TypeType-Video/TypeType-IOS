import SwiftUI

struct LiveVideoLibraryActionsView: View {
  @StateObject private var viewModel: LiveVideoLibraryActionsViewModel
  let video: LiveVideoItem
  let dependencies: AppDependencies
  @State private var createsPlaylist = false
  @Environment(\.liveWatchExtrasEnabled) private var extrasEnabled
  @State private var presentsDownload = false
  @ObservedObject private var playbackCoordinator: LivePlaybackCoordinator

  init(video: LiveVideoItem, dependencies: AppDependencies) {
    self.video = video
    self.dependencies = dependencies
    playbackCoordinator = dependencies.playbackCoordinator
    _viewModel = StateObject(
      wrappedValue: LiveVideoLibraryActionsViewModel(
        video: video,
        library: dependencies.libraryService,
        reactions: dependencies.videoReactions,
        playlistService: dependencies.playlistsService
      )
    )
  }

  var body: some View {
    // Labelled capsules: the row scrolls sideways instead of squeezing on narrow screens.
    ScrollView(.horizontal, showsIndicators: false) {
      actionsRow
    }
    .scrollClipDisabled()
    .frame(maxWidth: .infinity, alignment: .leading)
    .disabled(viewModel.isBusy || video.title.isEmpty)
    .sensoryFeedback(.selection, trigger: viewModel.reaction) { _, _ in !viewModel.isLoading }
    .sheet(isPresented: $createsPlaylist) {
      LivePlaylistEditorSheet(
        title: "New playlist",
        actionTitle: "Create"
      ) { name, description in
        Task {
          if await viewModel.createPlaylist(
            name: name,
            description: description
          ) {
            createsPlaylist = false
          }
        }
      }
    }
    .sheet(isPresented: $presentsDownload) {
      LiveDownloadSheet(video: video, dependencies: dependencies)
    }
    .alert("Library", isPresented: errorBinding) {
      Button("OK") { viewModel.dismissError() }
    } message: {
      Text(viewModel.errorMessage ?? "")
    }
    .task(id: extrasEnabled) {
      guard extrasEnabled else { return }
      await viewModel.prepare()
    }
    .accessibilityIdentifier("live.video.library-actions")
  }

  private var playlistMenu: some View {
    Menu {
      if viewModel.playlists.isEmpty {
        Text("No custom playlists")
      } else {
        ForEach(viewModel.playlists) { playlist in
          Button {
            Task { await viewModel.toggle(playlist) }
          } label: {
            Label(
              playlist.name,
              systemImage: viewModel.contains(playlist)
                ? "checkmark.circle.fill"
                : "circle"
            )
          }
        }
      }
      Divider()
      Button("New playlist...", systemImage: "plus") {
        createsPlaylist = true
      }
    } label: {
      LiveActionCapsule(systemImage: "rectangle.stack.badge.plus", title: "Save")
    }
    .buttonStyle(.plain)
    .accessibilityLabel("Save to playlist")
    .accessibilityIdentifier("live.video.save-playlist")
  }

  private var actionsRow: some View {
    HStack(spacing: 8) {
      actionButton(
        systemImage: viewModel.reaction == .like ? "hand.thumbsup.fill" : "hand.thumbsup",
        title: "Like",
        label: viewModel.reaction == .like ? "Liked" : "Like",
        isActive: viewModel.reaction == .like
      ) {
        Task { await viewModel.toggle(.like) }
      }
      .accessibilityIdentifier("live.video.like")

      if viewModel.offersDislike {
        actionButton(
          systemImage: viewModel.reaction == .dislike ? "hand.thumbsdown.fill" : "hand.thumbsdown",
          title: "Dislike",
          label: viewModel.reaction == .dislike ? "Disliked" : "Dislike",
          isActive: viewModel.reaction == .dislike
        ) {
          Task { await viewModel.toggle(.dislike) }
        }
        .accessibilityIdentifier("live.video.dislike")
      }

      actionButton(
        systemImage: viewModel.isInWatchLater
          ? "clock.badge.checkmark"
          : "clock",
        title: "Later",
        label: viewModel.isInWatchLater ? "Saved for later" : "Watch later",
        isActive: viewModel.isInWatchLater
      ) {
        Task { await viewModel.toggleWatchLater() }
      }
      .accessibilityIdentifier("live.video.watch-later")

      playlistMenu

      LivePlayOnTVMenu(video: video, isCapsule: true) { playbackCoordinator.controller?.pause() }

      if let shareURL {
        LiveShareAsLinkButton(
          typeTypeURL: shareURL,
          originalURL: LiveShareURLBuilder.original(
            sourceURL: video.url
          )
        ) {
          LiveActionCapsule(systemImage: "square.and.arrow.up", title: "Share")
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Share")
        .accessibilityIdentifier("live.video.share")
      }

      actionButton(
        systemImage: "arrow.down.circle",
        title: "Download",
        label: "Download",
        isActive: false
      ) {
        presentsDownload = true
      }
      .accessibilityIdentifier("live.video.download")

      LivePlaybackSleepTimerMenu(coordinator: playbackCoordinator) {
        LiveActionCapsule(systemImage: "timer", title: "Timer", isActive: playbackCoordinator.sleepTimer.isActive)
      }
      .accessibilityLabel("Sleep timer")
      .accessibilityIdentifier("live.video.sleep-timer")
    }
  }

  private func actionButton(
    systemImage: String,
    title: LocalizedStringKey,
    label: LocalizedStringKey,
    isActive: Bool,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      LiveActionCapsule(systemImage: systemImage, title: title, isActive: isActive)
    }
    .buttonStyle(.plain)
    .accessibilityLabel(label)
    .accessibilityAddTraits(isActive ? .isSelected : [])
  }

  private var shareURL: URL? {
    LiveShareURLBuilder.video(
      serverURL: dependencies.serverStore.selectedServer()?.baseURL,
      sourceURL: video.url
    )
  }

  private var errorBinding: Binding<Bool> {
    Binding(
      get: { viewModel.errorMessage != nil },
      set: { if !$0 { viewModel.dismissError() } }
    )
  }
}
