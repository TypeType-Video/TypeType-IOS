import SwiftUI

// A sign laid on the picture: small to the eye, 44 points to the finger.
struct LiveOverPictureButton: View {
  let icon: String
  let label: LocalizedStringKey
  let identifier: String
  let action: () -> Void

  var body: some View {
    Button(action: action) { LiveOverPictureSymbol(icon: icon) }
      .buttonStyle(LivePressStyle())
      .accessibilityLabel(label)
      .accessibilityIdentifier(identifier)
  }
}

struct LiveOverPictureSymbol: View {
  let icon: String

  var body: some View {
    Image(systemName: icon)
      .font(.system(size: 19, weight: .semibold))
      .contentTransition(.symbolEffect(.replace))
      .foregroundStyle(.white)
      .shadow(color: .black.opacity(0.45), radius: 5)
      .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
      .contentShape(Rectangle())
  }
}
