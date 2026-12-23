import SwiftUI

struct LiveDeviceLinkView: View {
  @StateObject private var viewModel: LiveDeviceLinkViewModel
  @FocusState private var codeFocused: Bool

  init(service: LiveDeviceLinkServiceProtocol) {
    _viewModel = StateObject(wrappedValue: LiveDeviceLinkViewModel(service: service))
  }

  var body: some View {
    List {
      if let request = viewModel.request {
        decisionSection(request)
      } else if let outcome = viewModel.outcome {
        outcomeSection(outcome)
      } else {
        codeSection
      }
    }
    .liveGroupedList()
    .navigationTitle("Sign in another device")
    .navigationBarTitleDisplayMode(.inline)
    .onAppear { codeFocused = viewModel.request == nil && viewModel.outcome == nil }
  }

  @ViewBuilder private var codeSection: some View {
    LiveSection {
      TextField("Device code", text: $viewModel.code)
        .textInputAutocapitalization(.characters)
        .autocorrectionDisabled()
        .font(.title.monospaced().weight(.semibold))
        .multilineTextAlignment(.center)
        .submitLabel(.continue)
        .focused($codeFocused)
        .onSubmit { Task { await viewModel.lookUp() } }
        .padding(.vertical, LiveSpace.tight)
        .accessibilityIdentifier("live.device-link.code")
    } footer: {
      footer("Enter the code shown on your TV or other device.")
    }
    mainButton("Continue") { await viewModel.lookUp() }
      .disabled(!viewModel.canLookUp)
      .accessibilityIdentifier("live.device-link.continue")
  }

  @ViewBuilder private func decisionSection(_ request: LiveDeviceLinkRequest) -> some View {
    LiveSection {
      VStack(spacing: LiveSpace.small) {
        LiveLittleTelevision(state: .testCard, size: 96)
        Text(verbatim: request.deviceName.isEmpty ? request.userCode : request.deviceName)
          .liveText(.section)
        Text("Sign in this device with your account?")
          .foregroundStyle(.secondary)
      }
      .multilineTextAlignment(.center)
      .frame(maxWidth: .infinity)
      .liveBareRow()
    } footer: {
      footer("Only sign in a device you are using yourself.")
    }
    LiveSection {
      mainButton("Sign it in") { await viewModel.approve() }
        .accessibilityIdentifier("live.device-link.approve")
      Button("Refuse", role: .destructive) { Task { await viewModel.deny() } }
        .frame(maxWidth: .infinity, minHeight: LiveTarget.minimum)
        .liveBareRow()
    }
    .disabled(viewModel.isBusy)
  }

  private func outcomeSection(_ outcome: LiveDeviceLinkViewModel.Outcome) -> some View {
    LivePageNotice(
      outcome == .approved ? .done : .empty,
      title: outcome == .approved ? "The device is signed in." : "The sign-in was refused.",
      actionTitle: "Sign in another device"
    ) {
      viewModel.reset()
      codeFocused = true
    }
    .listRowBackground(Color.clear)
  }

  private func mainButton(_ title: LocalizedStringKey, action: @escaping () async -> Void) -> some View {
    Button {
      Task { await action() }
    } label: {
      Group {
        if viewModel.isBusy { ProgressView() } else { Text(title) }
      }
      .frame(maxWidth: .infinity)
    }
    .liveProminentButton()
    .liveBareRow()
  }

  private func footer(_ hint: LocalizedStringKey) -> some View {
    VStack(alignment: .leading, spacing: LiveSpace.tight) {
      if let failure = viewModel.failure {
        Text(failure)
          .foregroundStyle(.red)
      }
      Text(hint)
    }
    .liveText(.detail)
    .foregroundStyle(.secondary)
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}
