import Foundation

extension LiveSABRPlaybackSession {
  // The player asks for sound and picture at the same time: both must wait for one session, never open two.
  func start() async throws -> LiveSABRPlaybackSnapshot {
    if let currentSnapshot { return currentSnapshot }
    if let startTask { return try await startTask.value }
    let task = Task { try await open() }
    startTask = task
    defer { startTask = nil }
    return try await task.value
  }

  private func open() async throws -> LiveSABRPlaybackSnapshot {
    guard let selectedVideo = preparation.video, let selectedAudio = preparation.audio else {
      throw LivePlaybackFailure.noPlayableSource
    }
    adopt(try await LivePlaybackDebugTrace.measure("sabr create") {
      try await openControl(
        videoItag: selectedVideo.itag,
        audioItag: selectedAudio.itag,
        audioTrackID: selectedAudio.audioTrackID
      )
    })
    attemptedVideoItags = [selectedVideo.itag]
    _ = try await LivePlaybackDebugTrace.measure("sabr window") { try await loadWindow() }
    let snapshot = try await LivePlaybackDebugTrace.measure("sabr index") { try await loadIndexedSnapshot() }
    startMaintenanceIfNeeded()
    return snapshot
  }
}
