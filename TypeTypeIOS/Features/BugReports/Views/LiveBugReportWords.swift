import SwiftUI

enum LiveBugReportWords {
  static let statuses = ["new", "triaged", "in_progress", "fixed", "closed"]
  static let categories = ["player", "audio_language", "subtitles", "ui", "functionality"]

  static func status(_ raw: String) -> LocalizedStringKey {
    switch raw {
    case "new": "New"
    case "triaged": "Triaged"
    case "in_progress": "In progress"
    case "fixed": "Fixed"
    case "closed": "Closed"
    default: LocalizedStringKey(raw)
    }
  }

  static func category(_ raw: String) -> LocalizedStringKey {
    switch raw {
    case "player": "Player"
    case "audio_language": "Audio"
    case "subtitles": "Subtitles"
    case "ui": "Interface"
    case "functionality": "Functionality"
    default: LocalizedStringKey(raw)
    }
  }
}
