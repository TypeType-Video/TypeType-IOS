import SwiftUI

extension View {
  // An alert, not a popover: a popover needs room beside its anchor, and turns into a full page or a sliver without it.
  func liveConfirm(
    isPresented: Binding<Bool>,
    title: String,
    message: String? = nil,
    confirmTitle: String,
    destructive: Bool = true,
    onConfirm: @escaping () -> Void
  ) -> some View {
    alert(Text(LocalizedStringKey(title)), isPresented: isPresented) {
      Button("Cancel", role: .cancel) {}
      Button(LocalizedStringKey(confirmTitle), role: destructive ? .destructive : nil, action: onConfirm)
    } message: {
      if let message, !message.isEmpty { Text(LocalizedStringKey(message)) }
    }
  }
}
