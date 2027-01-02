import SwiftUI

struct LiveNotificationChannelsSection: View {
  @ObservedObject var viewModel: LiveNotificationSettingsViewModel
  let channels: [LiveNotificationChannel]
  @Environment(\.themePalette) private var palette
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  var body: some View {
    LiveSection {
      ForEach(channels) { channel in
        Toggle(isOn: binding(for: channel.preference)) {
          HStack(spacing: LiveSpace.small) {
            LiveRemoteImage(url: channel.avatarURL)
              .frame(width: 32, height: 32)
              .clipShape(Circle())
              .accessibilityHidden(true)
            Text(channel.name)
              .lineLimit(1)
          }
        }
        .disabled(viewModel.isBulkUpdating || viewModel.updatingURLs.contains(channel.id))
        .accessibilityIdentifier("live.notification-settings.\(channel.id)")
      }
    } header: {
      headerLayout {
        Text("Channels").liveSectionHeader()
        bulkButton("Turn all on", enabled: viewModel.canEnableAll) {
          Task { await viewModel.setAllEnabled(true) }
        }
        .accessibilityIdentifier("live.notification-settings.enable-all")
        bulkButton("Turn all off", enabled: viewModel.canDisableAll) {
          Task { await viewModel.setAllEnabled(false) }
        }
        .accessibilityIdentifier("live.notification-settings.disable-all")
      }
      .textCase(nil)
    } footer: {
      if !channels.contains(where: { $0.preference.enabled }) {
        Text("No channel is on yet: turn on the channels whose new videos should reach this phone.")
      }
    }
  }

  private var headerLayout: AnyLayout {
    dynamicTypeSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: LiveSpace.small))
      : AnyLayout(HStackLayout(spacing: LiveSpace.small))
  }

  private func bulkButton(
    _ title: LocalizedStringKey,
    enabled: Bool,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      Text(title)
        .liveText(.detail).fontWeight(.semibold)
        .foregroundStyle(enabled ? palette.accent : Color.secondary)
        .fixedSize()
    }
    .buttonStyle(.plain)
    .disabled(!enabled)
  }

  private func binding(for preference: LiveChannelNotificationPreference) -> Binding<Bool> {
    Binding(
      get: { preference.enabled },
      set: { enabled in Task { await viewModel.setEnabled(enabled, for: preference) } }
    )
  }
}

struct LiveNotificationPermissionSection: View {
  @ObservedObject var viewModel: LiveNotificationSettingsViewModel
  @AppStorage(LiveNotificationAlerts.lastBackgroundCheckKey) private var lastBackgroundCheck = 0.0

  var body: some View {
    LiveSection {
      switch viewModel.permissionStatus {
      case .unknown:
        LabeledContent("Status") { Text("Unavailable") }
      case .notDetermined:
        Button {
          Task { await viewModel.requestPermission() }
        } label: {
          HStack {
            Text("Allow notifications")
            Spacer()
            if viewModel.isRequestingPermission { ProgressView() }
          }
        }
        .disabled(viewModel.isRequestingPermission)
      case .granted, .provisional, .ephemeral:
        Label("Notifications allowed", systemImage: "checkmark.circle.fill")
          .foregroundStyle(.green)
      case .denied:
        VStack(alignment: .leading, spacing: LiveSpace.tight) {
          Label("Notifications are off for TypeType in iOS", systemImage: "bell.slash")
          Button("Open iOS Settings", action: openSettings)
        }
      }
      if UIApplication.shared.backgroundRefreshStatus != .available {
        VStack(alignment: .leading, spacing: LiveSpace.tight) {
          Label("Background App Refresh is off for TypeType", systemImage: "arrow.clockwise.circle")
          Text("Without it, iOS cannot look for new videos and lives while TypeType is closed.")
            .liveText(.detail)
            .foregroundStyle(.secondary)
          Button("Open iOS Settings", action: openSettings)
        }
        .accessibilityIdentifier("live.notification-settings.background-refresh")
      } else if viewModel.permissionStatus.allowsAlerts {
        LabeledContent("Last check in the background") {
          if lastBackgroundCheck > 0 {
            Text(Date(timeIntervalSince1970: lastBackgroundCheck), format: .relative(presentation: .named))
          } else {
            Text("None yet")
          }
        }
        .accessibilityIdentifier("live.notification-settings.last-background-check")
      }
    } header: {
      Text("On this device").liveSectionHeader()
    } footer: {
      Text("iOS decides when TypeType can look for new videos and lives in the background, so a notification can arrive late. If you swipe TypeType away in the app switcher, it stops looking until you open it again.")
    }
  }

  private func openSettings() {
    if let url = URL(string: UIApplication.openSettingsURLString) {
      UIApplication.shared.open(url)
    }
  }
}
