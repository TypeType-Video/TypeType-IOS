import SwiftUI

struct LiveYouTubeImportCountsView: View {
  let title: LocalizedStringKey
  let counts: LiveYouTubeImportCounts

  var body: some View {
    VStack(alignment: .leading, spacing: LiveSpace.tight) {
      Text(title).liveText(.strong)
      count("Subscriptions", counts.subscriptions)
      count("Playlists", counts.playlists)
      count("Playlist videos", counts.playlistItems)
      count("Liked videos", counts.favorites)
      count("Watch later", counts.watchLater)
      count("History", counts.history)
    }
    .liveText(.detail)
  }

  private func count(_ title: LocalizedStringKey, _ value: Int) -> some View {
    HStack {
      Text(title)
      Spacer()
      Text(value, format: .number)
        .monospacedDigit()
        .foregroundStyle(.secondary)
    }
  }
}

struct LiveYouTubeImportReportView: View {
  let report: LiveYouTubeImportReport

  var body: some View {
    VStack(alignment: .leading, spacing: LiveSpace.hair) {
      Label("Import completed", systemImage: "checkmark.circle.fill")
        .foregroundStyle(.green)
      result("Subscriptions", report.subscriptions)
      result("Playlists", report.playlists)
      result("Playlist videos", report.playlistItems)
      result("Liked videos", report.favorites)
      result("Watch later", report.watchLater)
      result("History", report.history)
      ForEach(report.warnings, id: \.self) {
        Label($0, systemImage: "exclamationmark.triangle")
      }
      ForEach(report.errors, id: \.self) {
        Label($0, systemImage: "xmark.octagon")
          .foregroundStyle(.red)
      }
    }
    .liveText(.detail)
  }

  private func result(_ title: LocalizedStringKey, _ value: LiveYouTubeImportStats) -> some View {
    VStack(alignment: .leading, spacing: 0) {
      Text(title)
      Text("\(value.imported) imported, \(value.skipped) skipped, \(value.failed) failed")
        .foregroundStyle(.secondary)
    }
    .accessibilityElement(children: .combine)
  }
}
