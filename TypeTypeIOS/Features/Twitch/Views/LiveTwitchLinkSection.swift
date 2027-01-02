import SwiftUI

struct LiveTwitchLinkSection: View {
  @StateObject private var model: LiveTwitchLinkViewModel
  @Environment(\.openURL) private var openURL

  init(service: LiveTwitchAccountServiceProtocol) {
    _model = StateObject(wrappedValue: LiveTwitchLinkViewModel(service: service))
  }

  var body: some View {
    LiveSection {
      if let device = model.device {
        VStack(alignment: .leading, spacing: LiveSpace.tight) {
          Text("Enter this code on twitch.tv/activate:")
          Text(verbatim: device.userCode)
            .font(.title.monospaced().weight(.bold))
            .textSelection(.enabled)
            .accessibilityIdentifier("live.linked.twitch-code")
          ProgressView().controlSize(.small)
        }
        if let url = URL(string: device.verificationURI) {
          Button("Open twitch.tv/activate") { openURL(url) }
        }
        Button("Cancel", role: .cancel) { model.cancel() }
      } else if model.isLinked {
        account
      } else if model.status == nil, model.error == nil {
        ProgressView()
      } else {
        Button("Link a Twitch account") { model.start() }
          .accessibilityIdentifier("live.linked.twitch-connect")
      }
    } header: {
      Text("Twitch").liveSectionHeader()
    } footer: {
      VStack(alignment: .leading, spacing: LiveSpace.tight) {
        if let error = model.error { Text(verbatim: error).foregroundStyle(.red) }
        Text("To chat, vote in polls and follow channels with your Twitch account.")
      }
      .liveText(.detail)
      .foregroundStyle(.secondary)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .task { await model.refresh() }
    .onDisappear { model.cancel() }
  }

  @ViewBuilder
  private var account: some View {
    Label {
      Text(verbatim: model.status?.name ?? "")
    } icon: {
      Image(systemName: model.isDisconnected ? "exclamationmark.triangle.fill" : "checkmark.seal.fill")
        .foregroundStyle(model.isDisconnected ? .orange : .green)
    }
    if model.isDisconnected {
      Text("Twitch disconnected this account. Link it again to get your lives back.")
        .foregroundStyle(.secondary)
      Button("Link again") { model.start() }
        .disabled(model.isBusy)
        .accessibilityIdentifier("live.linked.twitch-relink")
    }
    Button("Unlink", role: .destructive) { Task { await model.unlink() } }
      .disabled(model.isBusy)
  }
}

struct LiveTwitchLinkPage: View {
  let service: LiveTwitchAccountServiceProtocol

  var body: some View {
    List { LiveTwitchLinkSection(service: service) }
      .liveGroupedList()
      .navigationTitle("Twitch")
      .navigationBarTitleDisplayMode(.inline)
  }
}
