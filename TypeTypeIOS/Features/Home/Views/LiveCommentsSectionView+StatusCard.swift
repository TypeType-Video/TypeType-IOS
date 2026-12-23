import SwiftUI

extension LiveCommentsSectionView {
  func statusCard<Actions: View>(
    title: LocalizedStringKey,
    message: Text,
    systemImage: String,
    @ViewBuilder actions: () -> Actions = { EmptyView() }
  ) -> some View {
    VStack(alignment: .leading, spacing: LiveSpace.small) {
      Label(title, systemImage: systemImage)
        .liveText(.strong)
      message
        .liveText(.detail)
        .foregroundStyle(.secondary)
      actions()
    }
    .padding(LiveSpace.small)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(
      palette.surface,
      in: RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous)
    )
  }
}
