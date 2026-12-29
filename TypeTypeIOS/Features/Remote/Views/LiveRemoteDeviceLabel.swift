import SwiftUI

struct LiveRemoteDeviceLabel: View {
  let device: LiveRemoteState

  var body: some View {
    Label {
      VStack(alignment: .leading, spacing: 2) {
        Text(verbatim: device.name)
        status
          .liveText(.detail)
          .foregroundStyle(.secondary)
          .lineLimit(2)
      }
    } icon: {
      Image(systemName: device.deviceID.hasPrefix("appletv-") ? "appletv" : "tv").foregroundStyle(.secondary)
    }
    .accessibilityElement(children: .combine)
  }

  private var status: Text {
    switch device.screen {
    case .standby: Text("Closed, will open by itself")
    case .player:
      if let title = device.video?.title, !title.isEmpty { Text("Playing: \(title)") } else { Text("Playing") }
    default: Text("Turned on")
    }
  }
}
