import UIKit

// Asked from UIKit: a SwiftUI alert shared by a page and its sheet is closed by the one that goes away.
@MainActor
enum LiveExternalLinkPrompt {
  static func ask(_ url: URL) {
    guard let front = LiveFrontController.current(), !(front is UIAlertController) else { return }
    // Nothing can be presented over a sheet on its way out.
    if let closing = front.presentedViewController?.transitionCoordinator {
      closing.animate(alongsideTransition: nil) { _ in Task { ask(url) } }
      return
    }
    front.present(alert(for: url), animated: true)
  }

  private static func alert(for url: URL) -> UIAlertController {
    let site = url.host ?? String(localized: "an external website")
    let alert = UIAlertController(
      title: String(localized: "Attention: You’re leaving TypeType"),
      message: String(localized: "This link opens \(site) outside the app."),
      preferredStyle: .alert
    )
    alert.addAction(UIAlertAction(title: String(localized: "Continue in browser"), style: .default) { _ in
      UIApplication.shared.open(url)
    })
    alert.addAction(UIAlertAction(title: String(localized: "Stay in TypeType"), style: .cancel))
    alert.view.tintColor = .label
    return alert
  }
}
