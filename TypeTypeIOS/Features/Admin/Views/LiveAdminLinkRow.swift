import SwiftUI

// A row that opens a page and shows it with the arrow of the system.
struct LiveAdminLinkRow<Content: View>: View {
  let action: () -> Void
  @ViewBuilder let content: Content

  var body: some View {
    Button(action: action) {
      HStack(spacing: LiveSpace.tight) {
        content
        Image(systemName: "chevron.right")
          .liveText(.detail).fontWeight(.semibold)
          .foregroundStyle(.tertiary)
          .accessibilityHidden(true)
      }
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
  }
}
