import SwiftUI

enum LiveWatchTab: String, CaseIterable, Identifiable {
  case upNext
  case comments
  case chapters

  var id: String { rawValue }

  var title: LocalizedStringKey {
    switch self {
    case .upNext: return "Up next"
    case .comments: return "Comments"
    case .chapters: return "Chapters"
    }
  }

  static func available(upNext: Bool, comments: Bool, chapters: Bool) -> [LiveWatchTab] {
    allCases.filter { tab in
      switch tab {
      case .upNext: return upNext
      case .comments: return comments
      case .chapters: return chapters
      }
    }
  }
}

extension [LiveWatchTab] {
  // A tab can go while it is open, such as the chapters when the next stream has none.
  func showing(_ selection: LiveWatchTab) -> LiveWatchTab? {
    contains(selection) ? selection : first
  }
}
