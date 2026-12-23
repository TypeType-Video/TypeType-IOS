import SwiftUI

struct TypeTypeSkeleton: View {
  var cornerRadius: CGFloat = 0
  @State private var dimmed = false
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
      .fill(.primary.opacity(0.13))
      .opacity(dimmed ? 0.5 : 1)
      .animation(reduceMotion ? nil : .easeInOut(duration: 0.85).repeatForever(autoreverses: true), value: dimmed)
      .onAppear { dimmed = true }
      .accessibilityHidden(true)
  }
}
