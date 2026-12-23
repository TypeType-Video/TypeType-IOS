import SwiftUI
import UIKit

struct LiveWelcomeField: View {
  let prompt: LocalizedStringKey
  let icon: String
  @Binding var text: String
  var isSecret = false
  var contentType: UITextContentType?
  var keyboard = UIKeyboardType.default
  var capitalization = TextInputAutocapitalization.never
  @State private var isRevealed = false
  @Environment(\.themePalette) private var palette

  var body: some View {
    HStack(spacing: LiveSpace.small) {
      Image(systemName: icon)
        .foregroundStyle(.secondary)
        .frame(width: 24)
        .accessibilityHidden(true)
      field
        .textContentType(contentType)
        .textInputAutocapitalization(capitalization)
        .autocorrectionDisabled()
        .keyboardType(keyboard)
        .accessibilityLabel(Text(prompt))
      if isSecret, !text.isEmpty {
        Button { isRevealed.toggle() } label: {
          Image(systemName: isRevealed ? "eye.slash" : "eye")
            .foregroundStyle(.secondary)
            .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.trailing, -LiveSpace.small)
        .accessibilityLabel(isRevealed ? "Hide password" : "Show password")
      }
    }
    .padding(.horizontal, LiveSpace.regular)
    .frame(minHeight: 52)
    .background(palette.groupedSurface, in: RoundedRectangle(cornerRadius: LiveRadius.card, style: .continuous))
  }

  @ViewBuilder private var field: some View {
    if isSecret, !isRevealed {
      SecureField(prompt, text: $text)
    } else {
      TextField(prompt, text: $text)
    }
  }
}
