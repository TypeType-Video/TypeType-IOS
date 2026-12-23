import SwiftUI

// Asks before leaving the app. A page and a sheet above it both can, but only the one in front may present.
struct LiveExternalLinks: ViewModifier {
  @ObservedObject var router: LiveLinkRouter
  let isInFront: Bool

  func body(content: Content) -> some View {
    content.externalLinkAlert(pendingURL: isInFront ? $router.external : .constant(nil))
  }
}
