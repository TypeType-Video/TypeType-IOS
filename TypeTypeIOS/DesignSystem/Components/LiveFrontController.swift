import UIKit

// UIKit refuses to present from a controller that is already covered.
@MainActor
enum LiveFrontController {
  static func current(in window: UIWindow? = nil) -> UIViewController? {
    var front = (window ?? activeWindow)?.rootViewController
    while let presented = front?.presentedViewController, !presented.isBeingDismissed {
      front = presented
    }
    return front
  }

  private static var activeWindow: UIWindow? {
    UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .first { $0.activationState == .foregroundActive }?
      .keyWindow
  }
}
