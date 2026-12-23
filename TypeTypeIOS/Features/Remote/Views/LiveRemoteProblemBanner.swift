import SwiftUI

struct LiveRemoteProblemBanner: View {
  let problem: LiveRemoteFailure
  let onDismiss: () -> Void

  var body: some View {
    HStack(spacing: LiveSpace.small) {
      Image(systemName: problem == .offline ? "tv.slash" : "exclamationmark.triangle")
      Text(message).liveText(.detail)
      Spacer(minLength: 0)
      Button(action: onDismiss) { Image(systemName: "xmark") }.accessibilityLabel(Text("Dismiss"))
    }
    .padding(LiveSpace.small)
    .background(Color.orange.opacity(0.16), in: RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous))
    .accessibilityElement(children: .combine)
  }

  private var message: LocalizedStringKey {
    switch problem {
    case .offline: "The TV is not connected any more. Open TypeType on it and try again."
    case .tooFast: "Too many presses in a second: the TV skipped some."
    case .unsupported: "This instance has no phone remote."
    case .refused: "The TV did not take this command."
    }
  }
}
