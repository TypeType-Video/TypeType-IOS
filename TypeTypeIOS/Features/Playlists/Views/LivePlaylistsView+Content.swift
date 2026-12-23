import SwiftUI

extension LivePlaylistsView {
  @ViewBuilder
  var content: some View {
    switch viewModel.state {
    case .idle, .loading:
      TypeTypeSkeletonList(layout: .cards, count: 4) { Task { await viewModel.reload() } }
    case let .failed(message):
      LivePageNotice.failure("Playlists unavailable", message: message) { Task { await viewModel.reload() } }
    case .loaded:
      loadedContent
    }
  }

  private var loadedContent: some View {
    ScrollView {
      LazyVGrid(
        columns: [GridItem(.adaptive(minimum: 150, maximum: 230), spacing: LiveSpace.regular, alignment: .top)],
        alignment: .leading, spacing: LiveSpace.wide
      ) {
        Section {
          collection(.favorites, videos: viewModel.favorites)
          collection(.watchLater, videos: viewModel.watchLater)
          ForEach(viewModel.playlists, content: card)
        }
        if !viewModel.saved.isEmpty {
          Section {
            ForEach(viewModel.saved, content: savedCard)
          } header: {
            Text("Saved public playlists")
              .livePageSectionTitle()
              .frame(maxWidth: .infinity, alignment: .leading)
          }
        }
      }
      .padding(.horizontal, LiveSpace.regular)
      .padding(.top, LiveSpace.small)
      .padding(.bottom, LiveSpace.wide)
    }
    .refreshable { await viewModel.reload() }
    .background(LiveThemeBackground().ignoresSafeArea())
  }

  private func collection(_ kind: LiveLibraryCollectionKind, videos: [LiveLibraryVideo]) -> some View {
    LivePlaylistCard(
      title: kind.title, cover: videos.first.flatMap { URL(string: $0.thumbnail) }, count: videos.count,
      identifier: "live.library.collection-card"
    ) { destination = .collection(kind) }
  }

  private func card(_ playlist: LivePlaylist) -> some View {
    LivePlaylistCard(
      title: playlist.name, detail: playlist.description,
      cover: playlist.videos.first.flatMap { URL(string: $0.thumbnail) }, count: playlist.videoCount,
      identifier: "live.playlists.card", onOpen: { destination = .playlist(playlist) },
      onRemove: { pendingDeletion = playlist }
    )
    .liveConfirmPopover(
      isPresented: Binding(get: { pendingDeletion?.id == playlist.id }, set: { if !$0 { pendingDeletion = nil } }),
      title: "Delete playlist?", message: "This action cannot be undone.", confirmTitle: "Delete"
    ) {
      Task { await viewModel.delete(playlist) }
      pendingDeletion = nil
    }
  }

  private func savedCard(_ playlist: LiveSavedPlaylist) -> some View {
    LivePlaylistCard(
      title: playlist.title, detail: playlist.uploaderName, cover: playlist.thumbnail, count: Int(playlist.streamCount),
      identifier: "live.saved-playlist.card", onOpen: { destination = .saved(playlist) },
      removeTitle: "Remove from library", onRemove: { pendingSaved = playlist }
    )
    .liveConfirmPopover(
      isPresented: Binding(get: { pendingSaved?.id == playlist.id }, set: { if !$0 { pendingSaved = nil } }),
      title: "Remove saved playlist?", message: "Only the saved reference is removed from your library.",
      confirmTitle: "Remove"
    ) {
      Task { await viewModel.removeSaved(playlist) }
      pendingSaved = nil
    }
  }
}
