import SwiftUI

struct ServerSetupView: View {
  @ObservedObject var coordinator: RootCoordinator
  @StateObject private var viewModel = ServerSetupViewModel()
  @State var pendingRemoval: ServerProfile?
  @FocusState private var field: Field?

  private enum Field { case address, name }

  var body: some View {
    LiveWelcomeStage(
      television: television, title: Text("Where is your TypeType?"),
      subtitle: Text("Choose the instance that keeps your account and private data."), isTyping: field != nil
    ) {
      VStack(spacing: LiveSpace.small) {
        LiveWelcomeField(prompt: "Server address", icon: "globe", text: $viewModel.url, contentType: .URL, keyboard: .URL)
          .focused($field, equals: .address)
          .submitLabel(.go)
          .onSubmit(connect)
          .accessibilityIdentifier("live.server.url")
        answer
        if isFound {
          LiveWelcomeField(prompt: "Name (optional)", icon: "tag", text: $viewModel.name, contentType: .organizationName, capitalization: .words)
            .focused($field, equals: .name)
            .submitLabel(.go)
            .onSubmit(connect)
            .accessibilityIdentifier("live.server.name")
            .transition(.opacity)
        }
        LiveWelcomeButton(title: "Connect", isBusy: viewModel.isConnecting, action: connect)
          .disabled(!viewModel.canConnect)
          .accessibilityIdentifier("live.server.connect")
      }
      if !coordinator.servers.isEmpty { savedServers }
    }
    .liveMotion(.natural, value: viewModel.check)
    .task(id: viewModel.url) { await viewModel.verify(using: coordinator) }
    .alert(item: $pendingRemoval) { server in
      Alert(
        title: Text("Remove \(server.name)?"),
        message: Text("This removes the instance and its saved session from this device."),
        primaryButton: .destructive(Text("Remove")) { coordinator.deleteServer(server) },
        secondaryButton: .cancel()
      )
    }
  }

  private var isFound: Bool {
    if case .found = viewModel.check { return true }
    return false
  }

  private var television: LiveLittleTelevision.State {
    if viewModel.errorMessage != nil { return .snow }
    switch viewModel.check {
    case .idle: return .testCard
    case .checking: return .zapping
    case let .found(metadata): return .tuned(metadata.logoURL)
    case .silent: return .snow
    }
  }

  @ViewBuilder private var answer: some View {
    if let message = viewModel.errorMessage ?? coordinator.connectionError {
      Text(message).liveText(.detail).foregroundStyle(.red).multilineTextAlignment(.center)
    } else {
      switch viewModel.check {
      case .idle:
        EmptyView()
      case .checking:
        Text("Checking instance…").liveText(.detail).foregroundStyle(.secondary)
      case .silent:
        Text("Nothing answers at this address yet.").liveText(.detail).foregroundStyle(.secondary)
      case let .found(metadata):
        VStack(spacing: 2) {
          Text(verbatim: metadata.name).liveText(.title)
          Text(metadata.guestAllowed ? "Open to guests" : "An account is needed").liveText(.detail).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("live.server.found")
      }
    }
  }

  private func connect() {
    Task { await viewModel.connect(using: coordinator) }
  }
}
