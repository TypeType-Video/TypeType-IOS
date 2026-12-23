import SwiftUI

enum LiveMotion {
  case quick
  case natural
  case ample

  func animation(reduced: Bool) -> Animation {
    guard !reduced else { return .easeInOut(duration: 0.2) }
    switch self {
    case .quick: return .spring(response: 0.24, dampingFraction: 0.9)
    case .natural: return .spring(response: 0.38, dampingFraction: 0.86)
    case .ample: return .spring(response: 0.5, dampingFraction: 0.88)
    }
  }

  // The finger's speed goes on into the spring, so a release never shows a stop.
  func animation(reduced: Bool, velocity: CGFloat) -> Animation {
    guard !reduced else { return animation(reduced: true) }
    switch self {
    case .quick: return .interpolatingSpring(duration: 0.24, bounce: 0.05, initialVelocity: velocity)
    case .natural: return .interpolatingSpring(duration: 0.38, bounce: 0.08, initialVelocity: velocity)
    case .ample: return .interpolatingSpring(duration: 0.5, bounce: 0.06, initialVelocity: velocity)
    }
  }

  @MainActor var current: Animation { animation(reduced: UIAccessibility.isReduceMotionEnabled) }
}

extension View {
  func liveMotion<Value: Equatable>(_ motion: LiveMotion, value: Value) -> some View {
    modifier(LiveMotionModifier(motion: motion, value: value))
  }
}

private struct LiveMotionModifier<Value: Equatable>: ViewModifier {
  let motion: LiveMotion
  let value: Value
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    content.animation(motion.animation(reduced: reduceMotion), value: value)
  }
}

extension AnyTransition {
  // Rises from where it belongs and goes back there; a plain fade when motion is reduced.
  static func liveRise(reduced: Bool) -> AnyTransition {
    reduced ? .opacity : .opacity.combined(with: .offset(y: LiveSpace.regular))
  }
}
