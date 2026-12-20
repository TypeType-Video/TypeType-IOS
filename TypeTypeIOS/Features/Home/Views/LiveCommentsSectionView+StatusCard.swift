import SwiftUI

extension LiveCommentsSectionView {
  func statusCard<Actions: View>(
    title: LocalizedStringKey,
    message: Text,
    systemImage: String,
    @ViewBuilder actions: () -> Actions = { EmptyView() }
  ) -> some View {
    VStack(alignment: .leading, spacing: 10) {
      Label(title, systemImage: systemImage)
        .font(.subheadline.weight(.semibold))
      message
        .font(.footnote)
        .foregroundStyle(.secondary)
      actions()
    }
    .padding(14)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(
      palette.surface,
      in: RoundedRectangle(cornerRadius: 12, style: .continuous)
    )
  }
}
