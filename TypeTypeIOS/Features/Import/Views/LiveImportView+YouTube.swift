import SwiftUI

extension LiveImportView {
  var youTubeSection: some View {
    LiveSection {
      Button {
        importsYouTube = true
      } label: {
        LivePlayerOptionLabel("Add Takeout archives", icon: "doc.badge.plus")
      }
      .tint(.primary)
      .disabled(viewModel.isRunning)
      NavigationLink {
        LiveTakeoutGuide()
      } label: {
        LivePlayerOptionLabel("How to export from YouTube", icon: "questionmark.circle")
      }
      archiveQueue
    } header: { Text("YouTube Takeout").liveSectionHeader() } footer: {
      Text("Archives are uploaded one at a time. Subscriptions, playlists, liked videos, Watch later, and history are synchronized with this TypeType account.")
    }
  }

  @ViewBuilder private var archiveQueue: some View {
    if !viewModel.youTubeArchives.isEmpty {
      if viewModel.isRunning {
        VStack(alignment: .leading, spacing: LiveSpace.tight) {
          ProgressView(value: viewModel.youTubeOverallProgress)
          Text("\(viewModel.completedYouTubeArchiveCount) of \(viewModel.youTubeArchives.count) archives completed")
          .liveText(.detail)
          .foregroundStyle(.secondary)
        }
      }
      ForEach(viewModel.youTubeArchives) { archive in
        LiveYouTubeImportArchiveRow(
          archive: archive,
          isActive: archive.id == viewModel.activeYouTubeArchiveID
        )
        .swipeActions {
          if !viewModel.isRunning {
            Button("Remove", role: .destructive) {
              viewModel.removeYouTubeArchive(id: archive.id)
            }
          }
        }
      }
      Button {
        Task { await viewModel.startYouTubeQueue() }
      } label: {
        Label(
          viewModel.completedYouTubeArchiveCount == 0
            ? "Start import" : "Import remaining archives",
          systemImage: "arrow.down.doc.fill"
        )
      }
      .disabled(!viewModel.canStartYouTubeQueue)
      .accessibilityIdentifier("live.import.youtube.start")
      Button("Clear queue", role: .destructive) {
        viewModel.clearYouTubeQueue()
      }
      .disabled(viewModel.isRunning)
    }
  }
}
