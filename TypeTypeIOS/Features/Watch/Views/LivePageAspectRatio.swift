import SwiftUI

extension View {
  // The player and the placeholder under it both use this: with one of them still, the page would slide under the video.
  func livePageAspectRatio(_ ratio: CGFloat) -> some View {
    modifier(LivePageAspectRatio(ratio: ratio))
  }
}

private struct LivePageAspectRatio: ViewModifier {
  let ratio: CGFloat
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    content.animation(reduceMotion ? nil : .easeInOut(duration: 0.3)) { $0.modifier(LiveAnimatableAspectRatio(ratio: ratio)) }
  }
}

// aspectRatio does not animate by itself: this lays the frame out again at every step.
private struct LiveAnimatableAspectRatio: ViewModifier, Animatable {
  var ratio: CGFloat

  var animatableData: CGFloat {
    get { ratio }
    set { ratio = newValue }
  }

  func body(content: Content) -> some View {
    content.aspectRatio(ratio, contentMode: .fit)
  }
}
