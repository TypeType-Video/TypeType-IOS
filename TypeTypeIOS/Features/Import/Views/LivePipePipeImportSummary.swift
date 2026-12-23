import SwiftUI

struct LivePipePipeImportSummary: View {
  let result: LivePipePipeRestoreResult

  var body: some View {
    VStack(alignment: .leading, spacing: LiveSpace.hair) {
      Label("Import completed", systemImage: "checkmark.circle.fill")
        .foregroundStyle(.green)
      Text("\(result.history) history entries")
      Text("\(result.subscriptions) subscriptions")
      Text("\(result.playlists) playlists")
      Text("\(result.playlistVideos) playlist videos")
      Text("\(result.progress) progress entries")
      Text("\(result.searchHistory) searches")
    }
    .liveText(.detail)
  }
}
