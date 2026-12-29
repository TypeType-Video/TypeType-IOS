import SwiftUI

struct LiveVideoRemoval {
  let title: LocalizedStringKey
  var systemImage = "trash"
  var role: ButtonRole? = .destructive
  let action: () -> Void
}

struct LiveVideoQuickActionsModifier: ViewModifier {
  @StateObject var viewModel: LiveVideoQuickActionsViewModel
  @State var presentsDownload = false
  @State var presentsPlaylists = false
  @State var presentsTVs = false
  @State var sharedURL: URL?
  // Run once the menu is gone: anything presented while it still closes comes out broken.
  @State var afterMenu: (() -> Void)?
  @ObservedObject var deArrowStore: LiveDeArrowStore
  @ObservedObject var playbackCoordinator: LivePlaybackCoordinator
  let dependencies: AppDependencies
  let onOpenChannel: (() -> Void)?
  let removal: LiveVideoRemoval?
  let onNotInterested: (() -> Void)?

  init(
    video: LiveVideoItem,
    dependencies: AppDependencies,
    onOpenChannel: (() -> Void)?,
    removal: LiveVideoRemoval?,
    onNotInterested: (() -> Void)?
  ) {
    self.dependencies = dependencies
    deArrowStore = dependencies.deArrowStore
    playbackCoordinator = dependencies.playbackCoordinator
    _viewModel = StateObject(
      wrappedValue: LiveVideoQuickActionsViewModel(
        video: video,
        dependencies: dependencies
      )
    )
    self.onOpenChannel = onOpenChannel
    self.removal = removal
    self.onNotInterested = onNotInterested
  }

  func body(content: Content) -> some View {
    content
      .environment(
        \.liveQuickActionsMenu,
        AnyView(
          quickActions
            .task {
              async let actions: Void = viewModel.prepare()
              async let branding: Void = deArrowStore.prepare(
                viewModel.video
              )
              _ = await (actions, branding)
            }
            .onDisappear {
              afterMenu?()
              afterMenu = nil
            }
        )
      )
      .sheet(isPresented: $presentsPlaylists) {
        LivePlaylistPickerSheet(video: viewModel.video, service: dependencies.playlistsService)
      }
      .sheet(isPresented: $presentsTVs) {
        LivePlayOnTVSheet(video: viewModel.video, toasts: dependencies.toasts, onPlayed: { playbackCoordinator.controller?.pause() })
      }
      .sheet(isPresented: $presentsDownload) {
        LiveDownloadSheet(
          video: viewModel.video,
          dependencies: dependencies
        )
      }
      .liveShareSheet(url: $sharedURL)
  }
}

extension EnvironmentValues {
  var liveQuickActionsMenu: AnyView? {
    get { self[LiveQuickActionsMenuKey.self] }
    set { self[LiveQuickActionsMenuKey.self] = newValue }
  }
}

extension View {
  func liveVideoQuickActions(
    video: LiveVideoItem,
    dependencies: AppDependencies,
    onOpenChannel: (() -> Void)? = nil,
    removal: LiveVideoRemoval? = nil,
    onNotInterested: (() -> Void)? = nil
  ) -> some View {
    modifier(
      LiveVideoQuickActionsModifier(
        video: video,
        dependencies: dependencies,
        onOpenChannel: onOpenChannel,
        removal: removal,
        onNotInterested: onNotInterested
      )
    )
  }
}
