import SwiftUI

struct LiveServerStatusBanner: View {
  @ObservedObject var monitor: LiveServerStatusMonitor

  var body: some View {
    if let message = monitor.message {
      HStack(spacing: LiveSpace.tight) {
        if monitor.isWaiting {
          ProgressView().controlSize(.small).tint(.white)
        } else if monitor.status.notice != nil {
          Image(systemName: "wrench.and.screwdriver.fill")
        } else {
          Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
        }
        Text(verbatim: message).liveText(.detail).fontWeight(.semibold).multilineTextAlignment(.leading)
      }
      .foregroundStyle(.white)
      .padding(.horizontal, LiveSpace.small)
      .padding(.vertical, LiveSpace.tight)
      .background(Color.black.opacity(0.85), in: Capsule())
      .overlay(Capsule().strokeBorder(.white.opacity(0.15)))
      .padding(.horizontal, LiveSpace.regular)
      .transition(.move(edge: .top).combined(with: .opacity))
      .accessibilityElement(children: .combine)
      .accessibilityAddTraits(.updatesFrequently)
      .accessibilityIdentifier("live.server.status")
    }
  }
}
