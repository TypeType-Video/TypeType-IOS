import SwiftUI

enum LiveHomeDestination: Hashable {
  case notifications
  case settings
}

struct LiveHomeAccountMenu: View {
  @ObservedObject var coordinator: RootCoordinator
  @ObservedObject var notificationCenter: LiveNotificationCenter
  let listsNotifications: Bool
  @Binding var destination: LiveHomeDestination?
  @Environment(\.horizontalSizeClass) private var sizeClass

  var body: some View {
    Group {
      if listsNotifications, coordinator.dependencies.hasPersistentAccount {
        Menu {
          Button { destination = .notifications } label: {
            Label(notificationTitle, systemImage: unread > 0 ? "bell.badge" : "bell")
          }
          .tint(.primary)
          Button(action: openSettings) { Label("Settings", systemImage: "gearshape") }
            .tint(.primary)
        } label: { avatar }
      } else {
        Button(action: openSettings) { avatar }
      }
    }
    .accessibilityLabel(Text("Account and settings"))
    .accessibilityValue(listsNotifications && unread > 0 ? Text("\(unread) unread notifications") : Text(verbatim: ""))
    .accessibilityIdentifier("live.home.settings")
  }

  private var avatar: some View {
    LiveToolbarAvatar(user: coordinator.currentUser, size: 30)
      .overlay(alignment: .topTrailing) {
        if listsNotifications, unread > 0 { Circle().fill(Color.red).frame(width: 10, height: 10).offset(x: 2, y: -2) }
      }
  }

  private func openSettings() {
    if sizeClass == .regular { coordinator.presentsSettings = true } else { destination = .settings }
  }

  private var unread: Int { notificationCenter.unreadCount }

  private var notificationTitle: String {
    unread > 0 ? String(localized: "Notifications, \(unread) unread") : String(localized: "Notifications")
  }
}

struct LiveHomeDestinationView: View {
  let destination: LiveHomeDestination
  let coordinator: RootCoordinator

  var body: some View {
    switch destination {
    case .notifications: LiveNotificationsView(dependencies: coordinator.dependencies)
    case .settings: LiveSettingsView(coordinator: coordinator)
    }
  }
}
