import SwiftUI
import UIKit

// Gestures on the view, not a Button: a long press added to a Button inside a ScrollView never fires.
struct LiveVideoPress: ViewModifier {
  let video: LiveVideoItem
  @Binding var showsActions: Bool
  let action: () -> Void
  @State private var isPressed = false
  @State private var opensActions = false
  @State private var didPrewarm = false
  @State private var pressTask: Task<Void, Never>?
  @Environment(\.livePrewarm) private var prewarm
  @Environment(\.liveQuickActionsMenu) private var menu
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    content
      .contentShape(Rectangle())
      .scaleEffect(isPressed && !reduceMotion ? 0.98 : 1)
      .liveMotion(.quick, value: isPressed)
      .onTapGesture(perform: action)
      .onLongPressGesture(minimumDuration: 0.45) {
        guard menu != nil else { return }
        opensActions = true
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
      } onPressingChanged: { pressing in
        pressed(pressing)
      }
      .hoverEffect(.lift)
  }

  private func pressed(_ pressing: Bool) {
    pressTask?.cancel()
    guard pressing else {
      isPressed = false
      if opensActions {
        opensActions = false
        showsActions = true
      }
      return
    }
    // A scroll also starts with a press: only a finger that stays put moves the card and prewarms.
    pressTask = Task {
      try? await Task.sleep(for: .milliseconds(120))
      guard !Task.isCancelled else { return }
      isPressed = true
      guard !didPrewarm else { return }
      didPrewarm = true
      prewarm?(video)
    }
  }
}
