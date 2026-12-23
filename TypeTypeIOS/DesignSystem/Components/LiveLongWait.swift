import SwiftUI

// A short wait shows only the shapes of the page. Past a few seconds the little television says it is still looking.
struct LiveLongWait: ViewModifier {
  let retry: (() -> Void)?
  @State private var isLong = false
  @Environment(\.themePalette) private var palette

  func body(content: Content) -> some View {
    content
      .overlay {
        if isLong {
          VStack(spacing: LiveSpace.regular) {
            LiveLittleTelevision(state: .zapping, size: 120)
            Text("Still looking. This takes longer than usual.")
              .liveText(.body)
              .multilineTextAlignment(.center)
            if let retry {
              Button("Try again", action: retry).buttonStyle(.bordered)
            }
          }
          .padding(LiveSpace.wide)
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .background(palette.background.opacity(0.92))
          .transition(.opacity)
          .accessibilityIdentifier("live.long-wait")
        }
      }
      .liveMotion(.ample, value: isLong)
      .task {
        guard (try? await Task.sleep(for: .seconds(6))) != nil else { return }
        isLong = true
      }
  }
}
