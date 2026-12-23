import SwiftUI

extension LivePlayerOptionsSheet {
  @ViewBuilder var danmakuSection: some View {
    if controller.supportsBulletComments, controller.bulletCommentsEnabled {
      LiveSection {
        slider("Speed", icon: "hare", value: binding(\.bulletCommentSpeed, setter: controller.setBulletCommentSpeed))
        slider("Size", icon: "textformat.size", value: binding(\.bulletCommentSize, setter: controller.setBulletCommentSize))
        if bulletCommentStore.state.isLoading {
          HStack {
            Text("Loading danmaku")
            Spacer()
            ProgressView()
          }
          .foregroundStyle(.secondary)
        } else if bulletCommentStore.state.comments.isEmpty {
          Text("No danmaku is available for this video.")
            .liveText(.detail)
            .foregroundStyle(.secondary)
        }
      } header: { Text("Danmaku").liveSectionHeader() }
    }
  }

  private func slider(_ title: LocalizedStringKey, icon: String, value: Binding<Double>) -> some View {
    VStack(alignment: .leading, spacing: LiveSpace.tight) {
      HStack {
        LivePlayerOptionLabel(title, icon: icon)
        Spacer()
        Text(value.wrappedValue, format: .number.precision(.fractionLength(1)))
          .monospacedDigit()
          .foregroundStyle(.secondary)
      }
      Slider(value: value, in: 0.5...2, step: 0.1)
        .accessibilityLabel(Text(title))
    }
  }
}
