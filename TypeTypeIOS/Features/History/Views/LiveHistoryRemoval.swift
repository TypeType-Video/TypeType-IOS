import SwiftUI

extension View {
  func liveHistoryRemoval(
    of item: LiveHistoryItem,
    pending: Binding<LiveHistoryItem?>,
    onConfirm: @escaping (LiveHistoryItem) -> Void
  ) -> some View {
    liveConfirmPopover(
      isPresented: Binding(
        get: { pending.wrappedValue?.id == item.id },
        set: { if !$0 { pending.wrappedValue = nil } }
      ),
      title: "Remove from history?",
      confirmTitle: "Remove"
    ) {
      pending.wrappedValue = nil
      onConfirm(item)
    }
  }
}
