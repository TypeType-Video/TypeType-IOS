import SwiftUI

// The stage ignores the keyboard so that the picture never moves: the chat makes room by itself, for the keyboard and
// for the emotes.
struct LiveTwitchChatLift: ViewModifier {
  let coverTop: CGFloat?
  @State private var keyboardTop: CGFloat?
  @State private var bottom: CGFloat = 0
  @State private var height: CGFloat = 0

  // What is left above a sheet drawn to the top is too small to show a chat.
  static let smallest: CGFloat = 120

  static func lift(bottom: CGFloat, height: CGFloat, covers: [CGFloat?]) -> CGFloat {
    guard let top = covers.compactMap({ $0 }).min() else { return 0 }
    return min(max(bottom - top, 0), max(height - smallest, 0))
  }

  func body(content: Content) -> some View {
    content
      .padding(.bottom, Self.lift(bottom: bottom, height: height, covers: [coverTop, keyboardTop]))
      .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
        bottom = frame.maxY
        height = frame.height
      }
      .animation(LiveMotion.natural.current, value: coverTop)
      .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { note in
        guard let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect,
          let screen = note.object as? UIScreen ?? UIApplication.shared.connectedScenes
            .compactMap({ ($0 as? UIWindowScene)?.screen }).first
        else { return }
        let duration = note.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? TimeInterval ?? 0.25
        withAnimation(.spring(duration: max(duration, 0.1), bounce: 0)) {
          keyboardTop = frame.minY < screen.bounds.height ? frame.minY : nil
        }
      }
  }
}
