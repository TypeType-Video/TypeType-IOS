import UIKit

@MainActor
enum LiveHaptics {
  case liked
  case chapter
  case docked

  func play() {
    switch self {
    case .liked: UIImpactFeedbackGenerator(style: .light).impactOccurred()
    case .chapter: UISelectionFeedbackGenerator().selectionChanged()
    case .docked: UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }
  }
}
