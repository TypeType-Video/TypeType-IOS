import SwiftUI

struct LivePlaylistDetailView: View {
  @Environment(\.dismiss) var dismiss
  let dependencies: AppDependencies
  let onChanged: () -> Void
  @StateObject var viewModel: LivePlaylistDetailViewModel
  @State var pendingRemoval: LivePlaylistVideo?
  @State var renamesPlaylist = false
  @State var confirmsDeletion = false
  @State var isPastHeader = false
  @State var editMode = EditMode.inactive

  init(playlist: LivePlaylist, dependencies: AppDependencies, onChanged: @escaping () -> Void) {
    self.dependencies = dependencies
    self.onChanged = onChanged
    _viewModel = StateObject(
      wrappedValue: LivePlaylistDetailViewModel(id: playlist.id, seed: playlist, service: dependencies.playlistsService)
    )
  }

  var body: some View {
    content
      .liveThemedPage()
      .liveAlbumBar(viewModel.playlist?.name ?? "", showsTitle: isPastHeader || editMode.isEditing)
      .toolbar { toolbarContent }
      .environment(\.editMode, $editMode)
      .liveRoutes()
      .task { await viewModel.prepare() }
      .onChange(of: viewModel.sort) { _, sort in if sort != .manual { editMode = .inactive } }
      .sheet(isPresented: $renamesPlaylist) { editor }
      .alert("Playlist", isPresented: errorBinding) {
        Button("OK") { viewModel.dismissError() }
      } message: {
        Text(viewModel.errorMessage ?? "")
      }
      .accessibilityIdentifier("live.playlist.detail")
  }

  @ViewBuilder private var editor: some View {
    if let playlist = viewModel.playlist {
      LivePlaylistEditorSheet(
        title: "Edit playlist", actionTitle: "Save", name: playlist.name, description: playlist.description
      ) { name, description in
        Task {
          if await viewModel.rename(name: name, description: description) {
            renamesPlaylist = false
            onChanged()
          }
        }
      }
    }
  }

  private var errorBinding: Binding<Bool> {
    Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.dismissError() } })
  }
}
