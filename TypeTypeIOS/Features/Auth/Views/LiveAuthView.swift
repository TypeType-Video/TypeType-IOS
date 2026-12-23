import SwiftUI

struct LiveAuthView: View {
  @ObservedObject var coordinator: RootCoordinator
  @StateObject private var viewModel = LiveAuthViewModel()
  @State private var showsResetPassword = false
  @FocusState private var field: LiveAuthField?

  var body: some View {
    LiveWelcomeStage(
      television: viewModel.isLoading ? .zapping : viewModel.errorMessage == nil ? .tuned(coordinator.instance?.logoURL) : .snow,
      title: viewModel.mode == .signIn ? Text("Sign in") : Text("Create account"),
      subtitle: Text(verbatim: instanceName), isTyping: field != nil
    ) {
      LiveAuthForm(coordinator: coordinator, viewModel: viewModel, field: $field) { showsResetPassword = true }
    }
    .overlay(alignment: .topLeading) {
      Button { coordinator.showServerSetup() } label: {
        Label("Servers", systemImage: "chevron.left")
          .liveText(.strong)
          .foregroundStyle(.primary)
          .padding(.horizontal, LiveSpace.regular)
          .frame(minHeight: LiveTarget.minimum)
          .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityLabel("Choose another TypeType instance")
    }
    .sheet(isPresented: $showsResetPassword) {
      LiveResetPasswordView(service: coordinator.dependencies.resetPasswordService)
    }
    .task { await viewModel.load(using: coordinator) }
  }

  private var instanceName: String {
    coordinator.instance?.name ?? coordinator.selectedServer?.name ?? "TypeType"
  }
}
