import SwiftUI

extension LiveHomeView {
  var heading: some View {
    LivePageHeading(
      title: "Home",
      value: Text(verbatim: viewModel.selectedServiceName),
      hasChoices: viewModel.services.count > 1 || viewModel.offersCategories,
      isPast: $isPastHeading
    ) {
      if viewModel.services.count > 1 { serviceChoices }
      if viewModel.offersCategories {
        Picker("Home page layout", selection: $layout) {
          ForEach(LiveHomeLayout.allCases) { Label($0.title, systemImage: $0.symbol).tag($0) }
        }
      }
    }
    .accessibilityIdentifier("live.home.service")
  }

  private var serviceChoices: some View {
    Section("Video service") {
      ForEach(viewModel.services) { service in
        Button {
          Task { await viewModel.selectService(service.id) }
        } label: {
          if service.id == viewModel.selectedServiceID {
            Label(service.name, systemImage: "checkmark")
          } else {
            Text(verbatim: service.name)
          }
        }
        .accessibilityIdentifier("live.home.service.\(service.id)")
      }
    }
  }

  // iOS 26 moves toolbar items that do not fit into a "More" button that opens nothing: with the largest text the bell
  // goes into the menu of the avatar.
  @ToolbarContentBuilder
  var accountsToolbar: some ToolbarContent {
    ToolbarItemGroup(placement: .topBarTrailing) {
      LiveRemoteToolbarButton()
      if showsBell {
        NavigationLink {
          LiveNotificationsView(dependencies: coordinator.dependencies)
        } label: {
          Image(systemName: "bell").foregroundStyle(Color.primary).overlay(alignment: .topTrailing) { unreadBadge }
        }
        .accessibilityLabel(
          notificationCenter.unreadCount > 0
            ? "Notifications, \(notificationCenter.unreadCount) unread"
            : "Notifications"
        )
        .accessibilityIdentifier("live.home.notifications")
      }
      LiveHomeAccountMenu(
        coordinator: coordinator, notificationCenter: notificationCenter,
        listsNotifications: coordinator.dependencies.hasPersistentAccount && !showsBell,
        destination: $destination
      )
    }
  }

  private var showsBell: Bool {
    coordinator.dependencies.hasPersistentAccount && !dynamicTypeSize.isAccessibilitySize
  }

  @ViewBuilder
  private var unreadBadge: some View {
    let count = notificationCenter.unreadCount
    if count > 0 {
      Text(verbatim: count > 99 ? "99+" : String(count))
        .liveText(.detail).fontWeight(.semibold)
        .foregroundStyle(.white)
        .lineLimit(1)
        .fixedSize()
        .padding(.horizontal, LiveSpace.hair)
        .frame(minWidth: 16, minHeight: 16)
        .background(Color.red, in: Capsule())
        .offset(x: 9, y: -7)
    }
  }
}
