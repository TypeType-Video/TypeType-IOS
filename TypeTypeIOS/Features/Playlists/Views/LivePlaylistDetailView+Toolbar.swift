import SwiftUI

extension LivePlaylistDetailView {
  @ToolbarContentBuilder
  var toolbarContent: some ToolbarContent {
    ToolbarItemGroup(placement: .topBarTrailing) {
      if editMode.isEditing {
        Button("Done") { editMode = .inactive }
          .fontWeight(.semibold)
          .accessibilityIdentifier("live.playlist.reorder.done")
      } else {
        options
      }
    }
  }

  private var options: some View {
    Menu {
      if viewModel.sort == .manual, viewModel.videos.count > 1 {
        Button("Reorder", systemImage: "arrow.up.arrow.down") { editMode = .active }
      }
      Button("Rename", systemImage: "pencil") { renamesPlaylist = true }
      Menu("Sort", systemImage: "line.3.horizontal.decrease") {
        Picker("Sort", selection: $viewModel.sort) {
          ForEach(LivePlaylistDetailViewModel.Sort.allCases) { Text($0.title).tag($0) }
        }
      }
      Divider()
      Button("Delete playlist", systemImage: "trash", role: .destructive) { confirmsDeletion = true }
    } label: {
      Label("Playlist options", systemImage: "ellipsis")
    }
    .accessibilityIdentifier("live.playlist.options")
    .liveConfirmPopover(
      isPresented: $confirmsDeletion, title: "Delete playlist?", message: "This action cannot be undone.",
      confirmTitle: "Delete"
    ) {
      Task {
        if await viewModel.delete() {
          onChanged()
          dismiss()
        }
      }
    }
  }
}
