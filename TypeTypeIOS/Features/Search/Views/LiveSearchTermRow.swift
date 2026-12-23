import SwiftUI

// One past or suggested search: a tap searches it, the arrow puts it back in the field to go on writing.
struct LiveSearchTermRow: View {
  let term: String
  let icon: String
  var typed = ""
  let onSearch: () -> Void
  let onFill: () -> Void

  var body: some View {
    HStack(spacing: 0) {
      Button(action: onSearch) {
        HStack(spacing: LiveSpace.small) {
          Image(systemName: icon)
            .foregroundStyle(.secondary)
            .frame(minWidth: LiveSpace.wide)
          text.lineLimit(1)
          Spacer(minLength: 0)
        }
        .frame(minHeight: LiveTarget.minimum)
        .contentShape(Rectangle())
      }
      .accessibilityLabel(Text(verbatim: term))
      Button(action: onFill) {
        Image(systemName: "arrow.up.left")
          .liveText(.detail).fontWeight(.semibold)
          .foregroundStyle(.secondary)
          .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
          .contentShape(Rectangle())
      }
      .accessibilityLabel(Text("Edit \(term)"))
    }
    .buttonStyle(.plain)
    .listRowInsets(EdgeInsets(top: 0, leading: LiveSpace.regular, bottom: 0, trailing: LiveSpace.hair))
    .listRowBackground(Color.clear)
    .listRowSeparator(.hidden)
  }

  // What the reader has not typed yet stands out.
  private var text: Text {
    guard !typed.isEmpty, let range = term.range(of: typed, options: [.caseInsensitive, .diacriticInsensitive, .anchored]) else {
      return Text(verbatim: term)
    }
    return Text(verbatim: String(term[range])).foregroundColor(.secondary)
      + Text(verbatim: String(term[range.upperBound...])).fontWeight(.semibold)
  }
}

extension View {
  func searchTermList() -> some View {
    listStyle(.plain)
      .scrollContentBackground(.hidden)
      .contentMargins(.top, 0, for: .scrollContent)
      .scrollDismissesKeyboard(.immediately)
  }
}
