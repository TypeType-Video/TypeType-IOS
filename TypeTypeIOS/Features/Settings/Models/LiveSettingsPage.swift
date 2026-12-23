import Foundation

enum LiveSettingsPage: String, Hashable, Identifiable {
  case accounts
  case appearance
  case player
  case notifications
  case content
  case algorithm
  case focus
  case rss
  case downloads
  case data
  case privacy
  case blocked
  case plugins
  case api
  case diagnostics
  case about
  case report
  case admin
  case reports

  var id: String { rawValue }

  struct Group: Identifiable {
    let title: String
    var pages: [LiveSettingsPage]

    var id: String { title }
  }

  static let groups = [
    Group(title: "Watching", pages: [.player, .downloads]),
    Group(title: "What you see", pages: [.content, .algorithm, .focus, .blocked, .notifications]),
    Group(title: "Look and feel", pages: [.appearance]),
    Group(title: "Your data", pages: [.privacy, .data, .rss, .plugins, .api]),
    Group(title: "Administration", pages: [.admin, .reports]),
    Group(title: "Help", pages: [.report, .diagnostics, .about]),
  ]

  var title: String {
    switch self {
    case .accounts: "Account and servers"
    case .appearance: "Appearance"
    case .player: "Player"
    case .notifications: "Push notifications"
    case .content: "Content"
    case .algorithm: "Algorithm"
    case .focus: "Focus"
    case .rss: "Private RSS feeds"
    case .downloads: "Downloads"
    case .data: "Data and backups"
    case .privacy: "Privacy"
    case .blocked: "Blocked"
    case .plugins: "Plugins"
    case .api: "API"
    case .diagnostics: "Diagnostics"
    case .about: "About"
    case .report: "Report a problem"
    case .admin: "Admin console"
    case .reports: "Manage bug reports"
    }
  }

  var subtitle: String {
    switch self {
    case .accounts: "Instances, accounts and YouTube sign-in"
    case .appearance: "Theme, color and font"
    case .player: "Playback, gestures, languages, SponsorBlock"
    case .notifications: "Channels that alert you"
    case .content: "Home page, DeArrow, hidden sections"
    case .algorithm: "How the home page is built"
    case .focus: "Fade the channels that distract you"
    case .rss: "Private links to your feeds"
    case .downloads: "Videos saved for offline viewing"
    case .data: "Import and export your data"
    case .privacy: "Watch history and stored activity"
    case .blocked: "Hidden channels, videos and keywords"
    case .plugins: "Plugins that work with your account"
    case .api: "Create and revoke keys for external apps."
    case .diagnostics: "Recent requests, for troubleshooting"
    case .about: "Versions and license"
    case .report: "Tell the people who run this server"
    case .admin: "People, sessions and rules of this server"
    case .reports: "What people reported on this server"
    }
  }

  var icon: String {
    switch self {
    case .accounts: "person.crop.circle"
    case .appearance: "paintpalette.fill"
    case .player: "play.fill"
    case .notifications: "bell.fill"
    case .content: "rectangle.stack.fill"
    case .algorithm: "slider.horizontal.3"
    case .focus: "scope"
    case .rss: "dot.radiowaves.up.forward"
    case .downloads: "arrow.down"
    case .data: "externaldrive.fill"
    case .privacy: "hand.raised.fill"
    case .blocked: "nosign"
    case .plugins: "puzzlepiece.extension.fill"
    case .api: "key.fill"
    case .diagnostics: "stethoscope"
    case .about: "info"
    case .report: "exclamationmark.bubble.fill"
    case .admin: "person.3.fill"
    case .reports: "tray.full.fill"
    }
  }
}
