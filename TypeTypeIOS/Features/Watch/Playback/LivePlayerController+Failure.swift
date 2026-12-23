import Foundation

extension LivePlayerController {
  func fail(with error: Error) {
    videoBlock = LiveVideoBlock(error)
    hasEnded = error as? LiveTwitchPlaybackError == .ended
    state = .failed(Self.message(for: error))
    stopPlaybackSession()
    if videoBlock?.isSkipped == true { onUnavailable?() }
  }
}
