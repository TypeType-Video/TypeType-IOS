import SwiftUI

struct LiveIncrementalLoadingTrigger: View {
  let canLoadMore: Bool
  let isLoading: Bool
  // A failed page waits for a tap: asking again by itself while the trigger is in view would flood the server.
  var hasFailed = false
  let label: LocalizedStringKey
  let identifier: String
  var retry: () -> Void = {}
  let action: () -> Void
  @State private var isNearViewport = false

  var body: some View {
    if canLoadMore {
      ZStack {
        if isLoading {
          ProgressView(label)
            .liveText(.detail)
            .transition(.opacity)
        } else if hasFailed {
          LiveRetryMoreButton(action: retry)
            .transition(.opacity)
        } else {
          Color.clear
        }
      }
      .frame(maxWidth: .infinity)
      .frame(height: isLoading || hasFailed ? LiveTarget.minimum : 2)
      // Position, not appearance: in a plain stack the trigger appears with the page, long before it is reached.
      .onGeometryChange(for: Bool.self) { proxy in
        guard let viewport = proxy.bounds(of: .scrollView) else { return true }
        return viewport.maxY + Self.lookahead >= 0
      } action: { near in
        isNearViewport = near
        if near { request() }
      }
      .onChange(of: isLoading) { _, loading in
        if !loading, isNearViewport { request() }
      }
      .accessibilityIdentifier(identifier)
    }
  }

  private static let lookahead: CGFloat = 600

  private func request() {
    guard canLoadMore, !isLoading, !hasFailed else { return }
    action()
  }
}

struct LiveRetryMoreButton: View {
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      Label("Try again", systemImage: "arrow.clockwise")
        .liveText(.strong)
        .frame(minHeight: LiveTarget.minimum)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityHint("The next page did not load.")
    .accessibilityIdentifier("live.retry-more")
  }
}
