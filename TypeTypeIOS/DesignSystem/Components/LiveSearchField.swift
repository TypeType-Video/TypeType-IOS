import SwiftUI

// The dark field used wherever a page searches inside itself.
struct LiveSearchField: View {
  let prompt: LocalizedStringKey
  @Binding var text: String
  var identifier = "live.search.field"
  var focus: FocusState<Bool>.Binding?
  var onSubmit: () -> Void = {}
  @Environment(\.themePalette) private var palette

  var body: some View {
    HStack(spacing: LiveSpace.tight) {
      Image(systemName: "magnifyingglass")
        .foregroundStyle(.secondary)
        .accessibilityHidden(true)
      field
        .submitLabel(.search)
        .onSubmit(onSubmit)
        .autocorrectionDisabled()
        .textInputAutocapitalization(.never)
        .accessibilityLabel(Text("Search"))
        .accessibilityIdentifier(identifier)
      if !text.isEmpty {
        Button { text = "" } label: {
          Image(systemName: "xmark.circle.fill")
            .foregroundStyle(.secondary)
            .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.trailing, -LiveSpace.small)
        .accessibilityLabel(Text("Clear search"))
      }
    }
    .padding(.horizontal, LiveSpace.small)
    .frame(minHeight: LiveTarget.minimum)
    .background(palette.groupedSurface, in: RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous))
  }

  @ViewBuilder private var field: some View {
    if let focus {
      TextField(prompt, text: $text).focused(focus)
    } else {
      TextField(prompt, text: $text)
    }
  }
}
