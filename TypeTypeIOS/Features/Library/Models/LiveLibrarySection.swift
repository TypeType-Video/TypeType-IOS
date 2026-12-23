import SwiftUI

enum LiveLibrarySection: String, CaseIterable, Codable, Identifiable {
  case history, favorites, watchLater, playlists, downloads

  var id: String { rawValue }

  // The name of the section in the layout the account shares with the other clients.
  var layoutID: String {
    self == .watchLater ? "watch-later" : rawValue
  }

  init?(layoutID: String) {
    guard let section = Self.allCases.first(where: { $0.layoutID == layoutID }) else { return nil }
    self = section
  }

  var title: LocalizedStringResource {
    switch self {
    case .history: return "History"
    case .favorites: return "Liked videos"
    case .watchLater: return "Watch later"
    case .playlists: return "Playlists"
    case .downloads: return "Downloads"
    }
  }

  var systemImage: String {
    switch self {
    case .history: return "clock.arrow.circlepath"
    case .favorites: return "hand.thumbsup"
    case .watchLater: return "clock"
    case .playlists: return "rectangle.stack"
    case .downloads: return "arrow.down.circle"
    }
  }

  // One colour per section so the strip reads at a glance; fixed (not theme driven) like the settings tiles.
  var tint: Color {
    switch self {
    case .history: return Color(red: 0.49, green: 0.42, blue: 0.95)
    case .favorites: return Color(red: 0.95, green: 0.28, blue: 0.31)
    case .watchLater: return Color(red: 0.93, green: 0.60, blue: 0.05)
    case .playlists: return Color(red: 0.13, green: 0.69, blue: 0.49)
    case .downloads: return Color(red: 0.18, green: 0.56, blue: 0.82)
    }
  }
}
