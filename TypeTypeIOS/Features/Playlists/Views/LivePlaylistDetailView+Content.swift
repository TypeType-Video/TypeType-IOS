import SwiftUI

extension LivePlaylistDetailView {
  @ViewBuilder
  var content: some View {
    switch viewModel.state {
    case .idle, .loading:
      TypeTypeSkeletonList(layout: .rows, count: 8) { Task { await viewModel.reload() } }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    case let .failed(message):
      LivePageNotice.failure("Playlist unavailable", message: message) { Task { await viewModel.reload() } }
    case .loaded:
      if let playlist = viewModel.playlist { loaded(playlist) }
    }
  }

  @ViewBuilder
  private func loaded(_ playlist: LivePlaylist) -> some View {
    if playlist.videos.isEmpty {
      LivePageNotice(
        .empty, title: "No videos", message: Text("Add videos from their details page using Save to playlist.")
      )
    } else {
      let videos = viewModel.videos
      List {
        if !editMode.isEditing {
          LiveAlbumHeader(
            title: playlist.name, about: playlist.description, cover: videos.first.flatMap { URL(string: $0.thumbnail) },
            count: videos.count, seconds: videos.reduce(0) { $0 + max($1.duration, 0) },
            isPast: $isPastHeader, onPlay: { play() }, onShuffle: { play(shuffle: true) }
          ) { EmptyView() }
            .albumRow(bottom: LiveSpace.small)
        }
        ForEach(videos) { video in
          row(video).albumRow(bottom: LiveSpace.tight)
        }
        .onMove { source, destination in
          Task { await viewModel.move(from: source, to: destination) }
        }
      }
      .listStyle(.plain)
      .scrollContentBackground(.hidden)
      .refreshable { await viewModel.reload() }
      .liveMotion(.natural, value: editMode.isEditing)
    }
  }

  private func row(_ video: LivePlaylistVideo) -> some View {
    LiveVideoCard(
      video: video.video, format: .row, deArrowStore: dependencies.deArrowStore,
      onChannel: { dependencies.openChannel(video.channelURL) }, action: { play(from: video.video) }
    )
    .liveVideoQuickActions(
      video: video.video,
      dependencies: dependencies,
      onOpenChannel: { dependencies.openChannel(video.channelURL) },
      removal: LiveVideoRemoval(title: "Remove from playlist") { pendingRemoval = video }
    )
    .moveDisabled(!editMode.isEditing)
    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
      Button("Remove", systemImage: "trash") { pendingRemoval = video }.tint(.red)
    }
    .liveConfirmPopover(
      isPresented: Binding(get: { pendingRemoval?.id == video.id }, set: { if !$0 { pendingRemoval = nil } }),
      title: "Remove video?", confirmTitle: "Remove"
    ) {
      Task { await viewModel.remove(video) }
      pendingRemoval = nil
    }
  }

  private func play(from video: LiveVideoItem? = nil, shuffle: Bool = false) {
    let first = dependencies.playbackCoordinator.startQueue(
      title: viewModel.playlist?.name ?? "",
      videos: viewModel.videos.map(\.video),
      startingAt: video,
      shuffle: shuffle
    )
    if let first { dependencies.playbackCoordinator.open(first) }
  }
}

private extension View {
  func albumRow(bottom: CGFloat) -> some View {
    listRowInsets(EdgeInsets(top: LiveSpace.tight, leading: LiveSpace.regular, bottom: bottom, trailing: LiveSpace.regular))
      .listRowBackground(Color.clear)
      .listRowSeparator(.hidden)
  }
}
