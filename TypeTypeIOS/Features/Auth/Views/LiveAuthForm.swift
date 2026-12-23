import SwiftUI

enum LiveAuthField {
  case name
  case identifier
  case password
}

struct LiveAuthForm: View {
  @ObservedObject var coordinator: RootCoordinator
  @ObservedObject var viewModel: LiveAuthViewModel
  var field: FocusState<LiveAuthField?>.Binding
  let onReset: () -> Void

  private var signsIn: Bool { viewModel.mode == .signIn }

  var body: some View {
    VStack(spacing: LiveSpace.small) {
      if viewModel.localLoginEnabled {
        fields
        if let message = viewModel.errorMessage { failure(message) }
        LiveWelcomeButton(title: signsIn ? "Sign in" : "Create account", isBusy: viewModel.isLoading, action: submit)
          .disabled(!viewModel.canSubmit)
          .accessibilityIdentifier("live.auth.submit")
      } else {
        Text("Local sign-in is disabled on this instance.").liveText(.text).foregroundStyle(.secondary)
        if let message = viewModel.errorMessage { failure(message) }
      }
      if viewModel.oidcEnabled {
        LiveWelcomeButton(title: "Continue with \(viewModel.oidcProviderName)", isMain: !viewModel.localLoginEnabled) {
          Task { await viewModel.continueWithOIDC(using: coordinator) }
        }
        .disabled(viewModel.isLoading)
        .accessibilityIdentifier("live.auth.oidc")
      }
      if coordinator.instance?.guestAllowed == true, signsIn {
        LiveWelcomeButton(title: "Continue as guest", isMain: false) {
          Task { await viewModel.continueAsGuest(using: coordinator) }
        }
        .disabled(viewModel.isLoading)
        .accessibilityIdentifier("live.auth.guest")
      }
      links
    }
    .liveMotion(.natural, value: viewModel.mode)
    .liveMotion(.quick, value: viewModel.errorMessage)
    .onChange(of: viewModel.identifier) { viewModel.clearError() }
    .onChange(of: viewModel.password) { viewModel.clearError() }
  }

  private var fields: some View {
    VStack(spacing: LiveSpace.tight) {
      if !signsIn {
        LiveWelcomeField(prompt: "Name", icon: "person", text: $viewModel.name, contentType: .name, capitalization: .words)
          .focused(field, equals: .name)
          .submitLabel(.next)
          .onSubmit { field.wrappedValue = .identifier }
          .transition(.opacity)
      }
      LiveWelcomeField(
        prompt: signsIn ? "Email or username" : "Email", icon: "envelope", text: $viewModel.identifier,
        contentType: .username, keyboard: .emailAddress
      )
      .focused(field, equals: .identifier)
      .submitLabel(.next)
      .onSubmit { field.wrappedValue = .password }
      LiveWelcomeField(
        prompt: "Password", icon: "lock", text: $viewModel.password, isSecret: true, contentType: signsIn ? .password : .newPassword
      )
      .focused(field, equals: .password)
      .submitLabel(.go)
      .onSubmit(submit)
    }
  }

  private func failure(_ message: String) -> some View {
    Text(message).liveText(.detail).foregroundStyle(.red).multilineTextAlignment(.center)
  }

  private var links: some View {
    ViewThatFits(in: .horizontal) {
      HStack { linkButtons }
      VStack(spacing: 0) { linkButtons }
    }
    .liveText(.strong)
    .buttonStyle(.plain)
    .foregroundStyle(.secondary)
  }

  @ViewBuilder private var linkButtons: some View {
    if signsIn {
      if viewModel.registrationAllowed { link("Create account") { viewModel.mode = .register } }
      if viewModel.localLoginEnabled { link("Forgot password?", action: onReset) }
    } else {
      link("Already registered? Sign in") { viewModel.mode = .signIn }
    }
  }

  private func link(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Text(title).frame(maxWidth: .infinity, minHeight: LiveTarget.minimum).contentShape(Rectangle())
    }
  }

  private func submit() {
    field.wrappedValue = nil
    Task { await viewModel.submit(using: coordinator) }
  }
}
