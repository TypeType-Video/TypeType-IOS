import SwiftUI

struct LiveAdminUserView: View {
  let currentUserID: String
  let accessService: LiveAdminAccessServiceProtocol
  @StateObject private var viewModel: LiveAdminUserViewModel
  @State private var confirmsSuspension = false
  @State private var confirmsReset = false

  init(
    user: LiveAdminUser,
    currentUserID: String,
    service: LiveAdminServiceProtocol,
    accessService: LiveAdminAccessServiceProtocol
  ) {
    self.currentUserID = currentUserID
    self.accessService = accessService
    _viewModel = StateObject(
      wrappedValue: LiveAdminUserViewModel(
        user: user,
        service: service
      )
    )
  }

  var body: some View {
    Form {
      LiveSection {
        TextField("Name", text: $viewModel.name)
        TextField("Email", text: $viewModel.email)
          .keyboardType(.emailAddress)
          .textInputAutocapitalization(.never)
        if viewModel.name != viewModel.user.name || viewModel.email != viewModel.user.email {
          Button("Save identity") { Task { await viewModel.saveIdentity() } }
            .disabled(viewModel.isBusy)
        }
      } header: { Text("Identity").liveSectionHeader() }

      LiveSection {
        Picker("Role", selection: $viewModel.role) {
          Text("User").tag("user")
          Text("Moderator").tag("moderator")
          Text("Admin").tag("admin")
        }
        .tint(.secondary)
        .disabled(isCurrentUser)
        if viewModel.role != viewModel.user.role {
          Button("Save role") { Task { await viewModel.saveRole() } }
            .disabled(isCurrentUser || viewModel.isBusy)
        }
        LabeledContent(
          "Content access",
          value: viewModel.user.accessMode == "allow_list"
            ? "Allow list"
            : "Unrestricted"
        )
        LabeledContent(
          "Email",
          value: viewModel.user.verified ? "Verified" : "Unverified"
        )
        NavigationLink("Configure allow list") {
          LiveAdminUserAccessView(
            userID: viewModel.user.id,
            service: accessService
          )
        }
      } header: { Text("Permissions").liveSectionHeader() }

      LiveSection {
        Button("Create password reset token") {
          confirmsReset = true
        }
        .tint(.primary)
        .disabled(viewModel.isBusy)
        .liveConfirmPopover(
          isPresented: $confirmsReset,
          title: "Create token?",
          message: "The reset token is shown in diagnostics logs and expires after 15 minutes.",
          confirmTitle: "Create token",
          destructive: false
        ) {
          Task { await viewModel.generateResetToken() }
        }
        Button(
          viewModel.user.suspended ? "Restore user" : "Suspend user",
          role: viewModel.user.suspended ? nil : .destructive
        ) {
          confirmsSuspension = true
        }
        .disabled(isCurrentUser || viewModel.isBusy)
        .liveConfirmPopover(
          isPresented: $confirmsSuspension,
          title: viewModel.user.suspended ? "Restore user?" : "Suspend user?",
          confirmTitle: viewModel.user.suspended ? "Restore" : "Suspend",
          destructive: !viewModel.user.suspended
        ) {
          Task { await viewModel.toggleSuspended() }
        }
      } header: { Text("Security").liveSectionHeader() }

      if let token = viewModel.resetToken {
        LiveSection {
          Text(token)
            .liveText(.detail).monospaced()
            .textSelection(.enabled)
          Text("This token is sensitive and should only be shared securely.")
            .liveText(.detail)
            .foregroundStyle(.secondary)
        } header: { Text("Password reset token").liveSectionHeader() }
      }

      if let message = viewModel.message {
        LiveSection {
          Label(message, systemImage: "checkmark.circle.fill")
        }
      }
    }
      .liveGroupedList()
    .navigationTitle(viewModel.user.name)
    .navigationBarTitleDisplayMode(.inline)
    .alert("Administration", isPresented: errorBinding) {
      Button("OK") { viewModel.dismissError() }
    } message: {
      Text(viewModel.errorMessage ?? "")
    }
    .accessibilityIdentifier("live.admin.user-detail")
  }

  private var isCurrentUser: Bool {
    viewModel.user.id == currentUserID
  }

  private var errorBinding: Binding<Bool> {
    Binding(
      get: { viewModel.errorMessage != nil },
      set: { if !$0 { viewModel.dismissError() } }
    )
  }
}
