import SwiftUI

struct LivePlayerOptionsSheet: View {
  @ObservedObject var controller: LivePlayerController
  @ObservedObject var coordinator: LivePlaybackCoordinator
  let dependencies: AppDependencies
  @ObservedObject var bulletCommentStore: LiveBulletCommentStore
  @Binding var cinemaMode: Bool
  @Environment(\.dismiss) private var dismiss
  @State var presentsReport = false
  @State var sponsorBlockEditor: LiveSponsorBlockEditorViewModel?
  @State private var detent = PresentationDetent.large

  init(
    controller: LivePlayerController,
    coordinator: LivePlaybackCoordinator,
    dependencies: AppDependencies,
    cinemaMode: Binding<Bool>
  ) {
    self.controller = controller
    self.coordinator = coordinator
    self.dependencies = dependencies
    bulletCommentStore = controller.bulletCommentStore
    _cinemaMode = cinemaMode
  }

  // The video has to stay in sight while its segments are placed.
  func sponsorBlockEditorPage(_ editor: LiveSponsorBlockEditorViewModel) -> some View {
    LiveSponsorBlockEditorView(editor: editor, controller: controller)
      .onAppear { detent = .medium }
      .onDisappear { detent = .large }
  }

  var body: some View {
    NavigationStack {
      Form {
        playbackSection
        qualitySection
        tracksSection
        presentationSection
        danmakuSection
        communitySection
        streamInformationSection
        reportSection
      }
      .liveGroupedList()
      .accessibilityIdentifier("live.player.options-sheet")
      .navigationTitle("Player options")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .confirmationAction) {
          Button("Done") { dismiss() }
        }
      }
    }
    .sheet(isPresented: $presentsReport) {
      NavigationStack {
        LiveReportIssueView(
          service: dependencies.bugReportsService,
          videoURL: coordinator.currentVideo?.url ?? ""
        )
        .toolbar {
          ToolbarItem(placement: .cancellationAction) {
            Button("Close") { presentsReport = false }
          }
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
