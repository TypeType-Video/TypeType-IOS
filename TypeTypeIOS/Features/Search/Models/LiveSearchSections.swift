// The answers of a search sorted by kind, in the order the service gave them.
struct LiveSearchSections: Equatable {
  var channels: [LiveChannelResult] = []
  var playlists: [LivePlaylistResult] = []
  var videos: [LiveVideoItem] = []

  init(_ results: [LiveSearchResult]) {
    for result in results {
      switch result {
      case let .channel(channel): channels.append(channel)
      case let .playlist(playlist): playlists.append(playlist)
      case let .video(video): videos.append(video)
      }
    }
  }
}
