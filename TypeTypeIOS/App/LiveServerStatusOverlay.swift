import SwiftUI

struct LiveServerStatusOverlay: ViewModifier {
  let monitor: LiveServerStatusMonitor?
  let active: Bool
  let isCovered: Bool
  let onBack: () -> Void

  func body(content: Content) -> some View {
    if let monitor {
      content
        .modifier(LiveServerStatusWatch(monitor: monitor, isCovered: isCovered, onBack: onBack))
        .task(id: active) {
          guard active else { return }
          await monitor.run()
        }
    } else {
      content
    }
  }
}

private struct LiveServerStatusWatch: ViewModifier {
  @ObservedObject var monitor: LiveServerStatusMonitor
  let isCovered: Bool
  let onBack: () -> Void

  func body(content: Content) -> some View {
    content
      .overlay(alignment: .top) {
        if !isCovered { LiveServerStatusBanner(monitor: monitor).padding(.top, LiveSpace.hair) }
      }
      .liveMotion(.quick, value: monitor.message)
      .onChange(of: monitor.message) { _, message in
        if let message { AccessibilityNotification.Announcement(message).post() }
      }
      .onChange(of: monitor.status.resumes) { onBack() }
  }
}
