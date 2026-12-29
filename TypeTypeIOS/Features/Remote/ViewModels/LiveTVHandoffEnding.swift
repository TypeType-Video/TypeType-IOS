import Foundation

extension LiveTVHandoff {
  enum Ending: Equatable {
    case takenBack
    case cancelled
    case offline
    case refused
    case silent
    case left
    case stopped
    case moved
  }
}

extension LiveTVHandoff.Ending {
  var message: String? {
    switch self {
    case .takenBack, .cancelled: nil
    case .offline: String(localized: "This TV is no longer online.")
    case .refused: String(localized: "The TV did not take the video.")
    case .silent: String(localized: "The TV did not answer.")
    case .left: String(localized: "The TV disconnected.")
    case .stopped: String(localized: "The TV stopped the video.")
    case .moved: String(localized: "The TV moved to another video.")
    }
  }
}
