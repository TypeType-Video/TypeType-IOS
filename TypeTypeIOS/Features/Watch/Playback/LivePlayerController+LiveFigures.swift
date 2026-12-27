import AVFoundation

extension LivePlayerController {
  func liveFigures(now: Date = Date()) -> LiveStreamFigures {
    var figures = LiveStreamFigures()
    guard isLiveStream, let item = player.currentItem, item.status == .readyToPlay else { return figures }
    figures.delay = LiveStreamFigures.delay(playing: item.currentDate(), now: now)
    let size = item.presentationSize
    if size.width > 0, size.height > 0 { figures.lines = Int(min(size.width, size.height).rounded()) }
    // Zero until the player has counted enough frames, and while paused.
    let rate = item.tracks.map(\.currentVideoFrameRate).max() ?? 0
    if figures.lines != nil, rate >= 1 { figures.frameRate = Int(rate.rounded()) }
    if let event = item.accessLog()?.events.last(where: { $0.segmentsDownloadedDuration > 0 }) {
      figures.bitsPerSecond = LiveStreamFigures.bitsPerSecond(
        bytes: event.numberOfBytesTransferred, mediaSeconds: event.segmentsDownloadedDuration
      )
    }
    let position = item.currentTime().seconds
    let loaded = item.loadedTimeRanges.map(\.timeRangeValue).filter { $0.start.seconds.isFinite && $0.duration.seconds > 0 }
    if position.isFinite {
      figures.ahead = LiveStreamFigures.ahead(of: position, loaded: loaded.map { $0.start.seconds...$0.end.seconds })
    }
    return figures
  }
}
