import SwiftUI

struct LiveChannelFamilyButton: View {
  let channelURL: String
  let name: String
  let avatarURL: String
  let service: LiveAllowedChannelsServiceProtocol
  @State private var allowed = false
  @State private var busy = false
  @State private var failed = false
  @Environment(\.themePalette) private var palette

  var body: some View {
    VStack(alignment: .leading, spacing: LiveSpace.tight) {
      if allowed {
        Label("In the family list", systemImage: "checkmark")
          .liveText(.detail)
          .foregroundStyle(.secondary)
          .accessibilityIdentifier("live.channel.family")
      } else {
        Button {
          Task { await allow() }
        } label: {
          Label("Add to the family list", systemImage: "figure.2.and.child.holdinghands")
            .liveText(.strong)
            .frame(maxWidth: .infinity, minHeight: LiveTarget.minimum)
            .background(palette.groupedSurface, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(busy)
        .accessibilityIdentifier("live.channel.family")
      }
      if failed {
        Text("The channel could not be added. Try again.")
          .liveText(.detail)
          .foregroundStyle(.red)
      }
    }
    .task(id: channelURL) {
      allowed = (try? await service.allowedChannelURLs())?.contains(channelURL) ?? false
    }
  }

  private func allow() async {
    guard !busy, !allowed else { return }
    busy = true
    defer { busy = false }
    do {
      try await service.allowForEveryone(channelURL: channelURL, name: name, avatarURL: avatarURL.isEmpty ? nil : avatarURL)
      allowed = true
      failed = false
    } catch {
      failed = true
    }
  }
}
