import SwiftUI
import UIKit

private struct LiveMiniPlayerInsetKey: EnvironmentKey {
  static let defaultValue: CGFloat = 0
}

extension EnvironmentValues {
  var liveMiniPlayerInset: CGFloat {
    get { self[LiveMiniPlayerInsetKey.self] }
    set { self[LiveMiniPlayerInsetKey.self] = newValue }
  }
}

extension View {
  // The last rows of a tab can scroll above the bar of the player. In the corner of an iPad it covers nothing.
  // Belongs on the first page of a stack, and holds for every page opened over it.
  func liveClearsMiniPlayer() -> some View {
    modifier(LiveMiniPlayerClearance())
  }
}

private struct LiveMiniPlayerClearance: ViewModifier {
  @Environment(\.liveMiniPlayerInset) private var inset
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass

  func body(content: Content) -> some View {
    content.background {
      LiveStackBottomInset(bottom: horizontalSizeClass == .regular ? 0 : inset).accessibilityHidden(true)
    }
  }
}

// A safe area set around a NavigationStack stops at its first page: only the controller hands it to the pushed ones.
private struct LiveStackBottomInset: UIViewControllerRepresentable {
  let bottom: CGFloat

  func makeUIViewController(context: Context) -> Probe { Probe() }

  func updateUIViewController(_ probe: Probe, context: Context) {
    probe.bottom = bottom
  }

  final class Probe: UIViewController {
    var bottom: CGFloat = 0 {
      didSet { apply() }
    }

    override func loadView() {
      view = UIView()
      view.isUserInteractionEnabled = false
    }

    override func viewWillAppear(_ animated: Bool) {
      super.viewWillAppear(animated)
      apply()
    }

    private func apply() {
      guard let stack = navigationController, stack.additionalSafeAreaInsets.bottom != bottom else { return }
      stack.additionalSafeAreaInsets.bottom = bottom
    }
  }
}
