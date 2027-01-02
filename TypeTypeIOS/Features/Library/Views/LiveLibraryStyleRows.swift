import SwiftUI

struct LiveLibraryStyleRows: View {
  @AppStorage(LiveLibraryStyle.storageKey) private var style = LiveLibraryStyle.standard

  var body: some View {
    ForEach(LiveLibraryStyle.allCases) { item in
      Button { style = item } label: {
        HStack(spacing: LiveSpace.small) {
          Text(item.title).foregroundStyle(Color.primary)
          Spacer(minLength: 0)
          if style == item {
            Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(Color.primary)
          }
        }
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityAddTraits(style == item ? .isSelected : [])
      .accessibilityIdentifier("live.library.style.\(item.rawValue)")
    }
  }
}
