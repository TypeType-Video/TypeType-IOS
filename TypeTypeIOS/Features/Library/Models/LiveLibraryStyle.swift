import SwiftUI

enum LiveLibraryStyle: String, CaseIterable, Identifiable {
  case strip
  case overview

  static let storageKey = "typetype.library.style"
  static let standard = LiveLibraryStyle.strip

  var id: String { rawValue }

  var title: LocalizedStringKey {
    switch self {
    case .strip: "One page for each section"
    case .overview: "History first"
    }
  }
}
