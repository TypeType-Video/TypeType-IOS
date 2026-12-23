import SwiftUI

// Floats over the page: the list under it does not move until it is tapped.
struct LiveNewVideosNotice: View {
  // Nil while there is nothing new.
  let title: String?
  var identifier = "live.new-videos"
  let action: () -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    ZStack(alignment: .top) {
      if let title {
        Button(action: action) {
          Label { Text(verbatim: title) } icon: { Image(systemName: "arrow.up") }
            .liveText(.strong)
            .padding(.horizontal, LiveSpace.regular)
            .frame(minHeight: LiveTarget.minimum)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .background { LiveBarGlass(cornerRadius: LiveTarget.minimum / 2) }
        .padding(.top, LiveSpace.tight)
        .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top)))
        .accessibilityHint("Goes back to the top of the list")
        .accessibilityIdentifier(identifier)
      }
    }
    .liveMotion(.natural, value: title)
    .onChange(of: title) { _, title in
      if let title { AccessibilityNotification.Announcement(title).post() }
    }
  }
}
