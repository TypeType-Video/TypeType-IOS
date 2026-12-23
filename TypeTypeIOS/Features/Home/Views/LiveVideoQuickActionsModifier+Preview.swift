import SwiftUI

extension LiveVideoQuickActionsModifier {
  var branding: LiveVideoBranding {
    deArrowStore.branding(for: viewModel.video)
  }

  func presentQueueResult(
    _ result: LivePlaybackQueueMutationResult
  ) {
    let message: String
    switch result {
    case .added:
      message = String(localized: "Added to playback queue")
    case .moved:
      message = String(localized: "Moved to play next")
    case .alreadyQueued:
      message = String(localized: "Already in playback queue")
    case .alreadyPlaying:
      message = String(localized: "Already playing")
    case .noActivePlayback:
      message = String(localized: "Start a video before building a queue")
    case .invalidVideo:
      message = String(localized: "This video cannot be queued")
    }
    viewModel.presentMessage(message)
  }
}
