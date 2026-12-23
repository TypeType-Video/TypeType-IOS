import SwiftUI

extension ServerSetupView {
  var savedServers: some View {
    VStack(alignment: .leading, spacing: 0) {
      Text("Saved instances").livePageSectionTitle()
      ForEach(coordinator.servers) { server in
        HStack(spacing: LiveSpace.small) {
          Button { Task { await coordinator.selectServer(server) } } label: { row(server) }
            .buttonStyle(.plain)
          Menu {
            Button("Remove instance", systemImage: "trash", role: .destructive) { pendingRemoval = server }
          } label: {
            Image(systemName: "ellipsis")
              .foregroundStyle(.secondary)
              .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
              .contentShape(Rectangle())
          }
          .tint(.secondary)
          .padding(.trailing, -LiveSpace.small)
          .accessibilityLabel("Options for \(server.name)")
        }
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private func row(_ server: ServerProfile) -> some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(verbatim: server.name).liveText(.strong)
      Text(verbatim: server.baseURL?.host() ?? server.baseURLString).liveText(.detail).foregroundStyle(.secondary).lineLimit(1)
    }
    .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
    .contentShape(Rectangle())
  }
}
