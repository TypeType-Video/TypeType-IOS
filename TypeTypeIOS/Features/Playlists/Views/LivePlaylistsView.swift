import SwiftUI

struct LivePlaylistsView: View {
  let dependencies: AppDependencies
  @ObservedObject var viewModel: LivePlaylistsViewModel
  @Binding var createsPlaylist: Bool
  @State var destination: Destination?
  @State var pendingDeletion: LivePlaylist?
  @State var pendingSaved: LiveSavedPlaylist?

  enum Destination: Hashable, Identifiable {
    case playlist(LivePlaylist)
    case saved(LiveSavedPlaylist)
    case collection(LiveLibraryCollectionKind)

    var id: Self { self }
  }

  var body: some View {
    content
      .liveRoutes()
      .navigationDestination(item: $destination, destination: page)
      .task { await viewModel.prepare() }
      .sheet(isPresented: $createsPlaylist) {
        LivePlaylistEditorSheet(title: "New playlist", actionTitle: "Create") { name, description in
          Task {
            if await viewModel.create(name: name, description: description) { createsPlaylist = false }
          }
        }
      }
      .alert("Playlists", isPresented: errorBinding) {
        Button("OK") { viewModel.dismissError() }
      } message: {
        Text(viewModel.errorMessage ?? "")
      }
      .accessibilityIdentifier("live.playlists.screen")
  }

  @ViewBuilder private func page(_ destination: Destination) -> some View {
    switch destination {
    case let .playlist(playlist):
      LivePlaylistDetailView(playlist: playlist, dependencies: dependencies) { Task { await viewModel.reload() } }
    case let .saved(saved):
      LivePublicPlaylistView(playlist: saved.searchResult, dependencies: dependencies)
    case let .collection(kind):
      LiveCollectionView(
        kind: kind, dependencies: dependencies,
        seed: kind == .watchLater ? viewModel.watchLater : viewModel.favorites
      )
      .navigationTitle(kind.title)
      .navigationBarTitleDisplayMode(.inline)
    }
  }

  private var errorBinding: Binding<Bool> {
    Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.dismissError() } })
  }
}
