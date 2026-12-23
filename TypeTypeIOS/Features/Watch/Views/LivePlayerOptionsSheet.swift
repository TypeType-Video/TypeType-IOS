import SwiftUI

struct LivePlayerOptionsSheet: View {
  @ObservedObject var controller: LivePlayerController
  @ObservedObject var coordinator: LivePlaybackCoordinator
  let dependencies: AppDependencies
  @ObservedObject var bulletCommentStore: LiveBulletCommentStore
  @Binding var cinemaMode: Bool
  let onPictureInPicture: (() -> Void)?
  @Environment(\.dismiss) private var dismiss
  @State var sponsorBlockEditor: LiveSponsorBlockEditorViewModel?
  @State var detent = PresentationDetent.medium

  init(
    controller: LivePlayerController,
    coordinator: LivePlaybackCoordinator,
    dependencies: AppDependencies,
    cinemaMode: Binding<Bool>,
    onPictureInPicture: (() -> Void)? = nil
  ) {
    self.controller = controller
    self.coordinator = coordinator
    self.dependencies = dependencies
    bulletCommentStore = controller.bulletCommentStore
    _cinemaMode = cinemaMode
    self.onPictureInPicture = onPictureInPicture
  }

  var pictureInPicture: (() -> Void)? {
    onPictureInPicture.map { start in
      { dismiss(); start() }
    }
  }

  var body: some View {
    NavigationStack {
      Form {
        Section {
          qualitySection
          speedSection
          subtitlesSection
        }
        tilesSection
        danmakuSection
        videoSection
      }
      .liveGroupedList()
      .listSectionSpacing(LiveSpace.regular)
      .contentMargins(.top, LiveSpace.tight, for: .scrollContent)
      .accessibilityIdentifier("live.player.options-sheet")
      .navigationTitle("Settings")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .confirmationAction) {
          Button { dismiss() } label: {
            Image(systemName: "xmark").liveText(.strong)
          }
          .tint(.primary)
          .accessibilityLabel("Close")
          .accessibilityIdentifier("live.player.options.close")
        }
      }
    }
    .task {
      guard sponsorBlockEditor == nil, let editor = dependencies.sponsorBlockEditor(for: controller) else { return }
      await editor.load()
      if editor.isAvailable { sponsorBlockEditor = editor }
    }
    .presentationDetents([.medium, .large], selection: $detent)
    .presentationBackgroundInteraction(.enabled(upThrough: .medium))
  }
}
