import SwiftUI

struct LiveVideoLibraryActionsView: View {
  @Environment(\.themePalette) private var palette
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
      actionsRow(spacing: 8)
        .padding(.vertical, 2)
    }
    .scrollClipDisabled()
    .frame(maxWidth: .infinity, alignment: .leading)
    .disabled(viewModel.isBusy)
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
      iconLabel("rectangle.stack.badge.plus", title: "Save", isActive: false)
    }
    .buttonStyle(.plain)
    .accessibilityLabel("Save to playlist")
    .accessibilityIdentifier("live.video.save-playlist")
  }

  private func actionsRow(spacing: CGFloat) -> some View {
    HStack(spacing: spacing) {
      iconButton(
        systemImage: viewModel.reaction == .like ? "hand.thumbsup.fill" : "hand.thumbsup",
        title: "Like",
        label: viewModel.reaction == .like ? "Liked" : "Like",
        isActive: viewModel.reaction == .like
      ) {
        Task { await viewModel.toggle(.like) }
      }
      .accessibilityIdentifier("live.video.like")

      if viewModel.offersDislike {
        iconButton(
          systemImage: viewModel.reaction == .dislike ? "hand.thumbsdown.fill" : "hand.thumbsdown",
          title: "Dislike",
          label: viewModel.reaction == .dislike ? "Disliked" : "Dislike",
          isActive: viewModel.reaction == .dislike
        ) {
          Task { await viewModel.toggle(.dislike) }
        }
        .accessibilityIdentifier("live.video.dislike")
      }

      iconButton(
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

      LivePlayOnTVMenu(video: video, iconOnly: true) { playbackCoordinator.controller?.pause() }

      if let shareURL {
        LiveShareAsLinkButton(
          typeTypeURL: shareURL,
          originalURL: LiveShareURLBuilder.original(
            sourceURL: video.url
          )
        ) {
          iconLabel("square.and.arrow.up", title: "Share", isActive: false)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Share")
        .accessibilityIdentifier("live.video.share")
      }

      iconButton(
        systemImage: "arrow.down.circle",
        title: "Download",
        label: "Download",
        isActive: false
      ) {
        presentsDownload = true
      }
      .accessibilityIdentifier("live.video.download")

      LivePlaybackSleepTimerMenu(coordinator: playbackCoordinator) {
        iconLabel("timer", title: "Timer", isActive: playbackCoordinator.sleepTimer.isActive)
      }
      .accessibilityLabel("Sleep timer")
      .accessibilityIdentifier("live.video.sleep-timer")
    }
  }

  private func iconButton(
    systemImage: String,
    title: LocalizedStringKey,
    label: LocalizedStringKey,
    isActive: Bool,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      iconLabel(systemImage, title: title, isActive: isActive)
    }
    .buttonStyle(.plain)
    .accessibilityLabel(label)
    .accessibilityAddTraits(isActive ? .isSelected : [])
  }

  private func iconLabel(
    _ systemImage: String,
    title: LocalizedStringKey,
    isActive: Bool
  ) -> some View {
    HStack(spacing: 6) {
      Image(systemName: systemImage)
        .font(.body.weight(.medium))
      Text(title)
        .font(.subheadline.weight(.semibold))
        .lineLimit(1)
    }
      .foregroundStyle(isActive ? Color.white : .primary)
      .padding(.horizontal, 14)
      .frame(height: 40)
      .contentShape(Capsule())
      .background {
        if #available(iOS 26.0, *) {
          Capsule()
            .fill(
              (isActive ? palette.accent : palette.rowBackground)
                .opacity(isActive ? 0.32 : 0.55)
            )
            .brightness(0.12)
            .glassEffect(
              .regular.tint(
                isActive ? palette.accent : palette.rowBackground
              ),
              in: .capsule
            )
        } else {
          Capsule().fill(
            isActive
              ? palette.accent.opacity(0.16)
              : palette.elevatedSurface
          )
          .overlay(
            Capsule().strokeBorder(
              isActive
                ? palette.accent.opacity(0.35)
                : Color.primary.opacity(0.14),
              lineWidth: 1
            )
          )
        }
      }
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
