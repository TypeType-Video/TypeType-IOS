import SwiftUI

struct LiveWatchActions: View {
  @StateObject private var viewModel: LiveVideoLibraryActionsViewModel
  let video: LiveVideoItem
  let likeCount: Int64
  let dependencies: AppDependencies
  @State private var presentsPlaylists = false
  @State private var presentsDownload = false
  @State private var presentsReport = false
  @State private var presentsTVs = false
  @State private var sharedURL: URL?
  @ObservedObject private var coordinator: LivePlaybackCoordinator
  @Environment(\.liveWatchExtrasEnabled) private var extrasEnabled

  init(video: LiveVideoItem, likeCount: Int64, dependencies: AppDependencies) {
    self.video = video
    self.likeCount = likeCount
    self.dependencies = dependencies
    coordinator = dependencies.playbackCoordinator
    _viewModel = StateObject(
      wrappedValue: LiveVideoLibraryActionsViewModel(
        video: video,
        library: dependencies.libraryService,
        reactions: dependencies.videoReactions
      )
    )
  }

  var body: some View {
    // Seven signs on one line; two lines when the text is so large that they would touch.
    ViewThatFits(in: .horizontal) {
      HStack(spacing: 0) { reactions; Spacer(minLength: LiveSpace.tight); others }
      VStack(alignment: .leading, spacing: 0) { reactions; others.padding(.leading, -LiveSpace.small) }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    // The last sign ends on the same margin as the text above it.
    .padding(.trailing, -LiveSpace.small)
    .disabled(viewModel.isBusy || video.title.isEmpty)
    .opacity(video.title.isEmpty ? 0.35 : 1)
    .onChange(of: viewModel.reaction) { _, reaction in
      if reaction == .like, !viewModel.isLoading { LiveHaptics.liked.play() }
    }
    .sheet(isPresented: $presentsPlaylists) {
      LivePlaylistPickerSheet(video: video, service: dependencies.playlistsService)
    }
    .sheet(isPresented: $presentsDownload) {
      LiveDownloadSheet(video: video, dependencies: dependencies)
    }
    .sheet(isPresented: $presentsTVs) {
      LivePlayOnTVSheet(video: video, toasts: dependencies.toasts, player: coordinator.controller)
    }
    .sheet(isPresented: $presentsReport) {
      NavigationStack {
        LiveReportIssueView(service: dependencies.bugReportsService, videoURL: video.url)
          .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { presentsReport = false } } }
      }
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
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("live.video.library-actions")
  }

  private var reactions: some View {
    LiveReactionButtons(reaction: viewModel.reaction, offersDislike: viewModel.offersDislike, likeCount: likeCount) { reaction in
      Task { await viewModel.toggle(reaction) }
    }
    .fixedSize()
  }

  private var others: some View {
    HStack(spacing: LiveSpace.tight) {
      Menu {
        Button(
          viewModel.isInWatchLater ? "Remove from Watch later" : "Add to Watch later",
          systemImage: viewModel.isInWatchLater ? "clock.badge.checkmark" : "clock"
        ) { Task { await viewModel.toggleWatchLater() } }
        Button("Save to playlist", systemImage: "rectangle.stack.badge.plus") { presentsPlaylists = true }
      } label: {
        LiveBareActionLabel(icon: viewModel.isInWatchLater ? "bookmark.fill" : "bookmark", isActive: viewModel.isInWatchLater)
      }
      .accessibilityLabel("Save")
      .accessibilityIdentifier("live.video.save")

      if video.isDownloadable {
        Button { presentsDownload = true } label: { LiveBareActionLabel(icon: "arrow.down.to.line") }
          .accessibilityLabel("Download")
          .accessibilityIdentifier("live.video.download")
      }

      if let shareURL {
        Menu {
          LiveShareLinks(typeTypeURL: shareURL, originalURL: LiveShareURLBuilder.original(sourceURL: video.url)) { sharedURL = $0 }
        } label: {
          LiveBareActionLabel(icon: "square.and.arrow.up")
        }
        .liveShareSheet(url: $sharedURL)
        .accessibilityLabel("Share")
        .accessibilityIdentifier("live.video.share")
      }

      Menu {
        LivePlayOnTVButton(video: video) { presentsTVs = true }
        LivePlaybackSleepTimerMenu(coordinator: coordinator) { Label("Sleep timer", systemImage: "timer") }
        if dependencies.hasPersistentAccount {
          Button("Report video", systemImage: "exclamationmark.bubble") { presentsReport = true }
        }
      } label: {
        LiveBareActionLabel(icon: coordinator.sleepTimer.isActive ? "timer" : "ellipsis", isActive: coordinator.sleepTimer.isActive)
      }
      .accessibilityLabel("More actions")
      .accessibilityIdentifier("live.video.more")
    }
    .buttonStyle(LivePressStyle())
    .tint(.primary)
  }

  private var shareURL: URL? {
    LiveShareURLBuilder.video(serverURL: dependencies.serverStore.selectedServer()?.baseURL, sourceURL: video.url)
  }

  private var errorBinding: Binding<Bool> {
    Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.dismissError() } })
  }
}
