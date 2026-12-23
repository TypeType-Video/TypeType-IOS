import SwiftUI
import UIKit

// Presented from UIKit: UIActivityViewController inside a SwiftUI .sheet renders a plain page instead of the system
// sheet.
enum LiveSystemSharePresenter {
  @MainActor
  static func present(_ url: URL, from source: UIView? = nil, onClose: @escaping () -> Void = {}) {
    guard let window = source?.window ?? activeWindow, var top = window.rootViewController else { return onClose() }
    while let presented = top.presentedViewController, !presented.isBeingDismissed {
      top = presented
    }
    let activity = UIActivityViewController(activityItems: [url], applicationActivities: nil)
    activity.completionWithItemsHandler = { _, _, _, _ in onClose() }
    // An iPad refuses to present it without an anchor.
    if let popover = activity.popoverPresentationController {
      let anchor: UIView = source ?? top.view
      popover.sourceView = anchor
      popover.sourceRect = source == nil ? CGRect(x: anchor.bounds.midX, y: anchor.bounds.midY, width: 0, height: 0) : anchor.bounds
      if source == nil { popover.permittedArrowDirections = [] }
    }
    top.present(activity, animated: true)
  }

  @MainActor
  private static var activeWindow: UIWindow? {
    UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .first { $0.activationState == .foregroundActive }?
      .keyWindow
  }
}

extension View {
  func liveShareSheet(url: Binding<URL?>) -> some View {
    background {
      if let shared = url.wrappedValue {
        LiveShareAnchor(url: shared) { url.wrappedValue = nil }.accessibilityHidden(true)
      }
    }
  }
}

private struct LiveShareAnchor: UIViewRepresentable {
  let url: URL
  let onClose: () -> Void

  func makeUIView(context: Context) -> AnchorView {
    let view = AnchorView()
    view.isUserInteractionEnabled = false
    view.share = { LiveSystemSharePresenter.present(url, from: $0, onClose: onClose) }
    return view
  }

  func updateUIView(_ view: AnchorView, context: Context) {}

  final class AnchorView: UIView {
    var share: ((UIView) -> Void)?

    override func didMoveToWindow() {
      super.didMoveToWindow()
      guard window != nil, let share else { return }
      self.share = nil
      // SwiftUI is still placing this view: presented right now, an iPad would anchor the sheet to an empty frame.
      DispatchQueue.main.async { [self] in share(self) }
    }
  }
}
