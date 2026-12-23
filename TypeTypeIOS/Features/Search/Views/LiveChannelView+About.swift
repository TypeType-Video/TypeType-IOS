import SwiftUI

extension LiveChannelView {
  var about: some View {
    Group {
      if let channel = viewModel.channel, !channel.description.isEmpty {
        InteractiveText(text: channel.description, font: .body, lineLimit: nil, onOpenURL: dependencies.linkRouter.open)
          .textSelection(.enabled)
      } else {
        Text("This channel has no description.").liveText(.body).foregroundStyle(.secondary)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .accessibilityIdentifier("live.channel.about")
  }

  var managesFamilyList: Bool {
    guard let serverID = dependencies.serverStore.selectedServer()?.id,
      let role = dependencies.sessionStore.session(forServerID: serverID)?.role
    else { return false }
    return role == "admin" || role == "moderator"
  }
}
