import SwiftUI

struct LiveResetPasswordView: View {
  let service: ResetPasswordServiceProtocol
  @Environment(\.dismiss) private var dismiss
  @State private var token = ""
  @State private var password = ""
  @State private var confirmation = ""
  @State private var isSubmitting = false
  @State private var errorMessage: String?

  var body: some View {
    NavigationStack {
      Form {
        LiveSection {
          TextField("Reset code", text: $token)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        } header: { Text("Reset code").liveSectionHeader() } footer: {
          Text("Ask the person who runs this server for a reset code, then paste it here.").liveSettingsFooter()
        }
        LiveSection {
          SecureField("Password", text: $password)
          SecureField("Confirm password", text: $confirmation)
        } header: { Text("New password").liveSectionHeader() } footer: {
          Text(isMismatched ? "The two passwords are different." : "At least 8 characters.").liveSettingsFooter()
        }
        if let errorMessage {
          LiveSection {
            Label(
              errorMessage,
              systemImage: "exclamationmark.triangle.fill"
            )
            .foregroundStyle(.red)
          }
        }
      }
        .liveGroupedList()
      .navigationTitle("Reset password")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Cancel") {
            dismiss()
          }
        }
        ToolbarItem(placement: .confirmationAction) {
          Button(isSubmitting ? "Updating…" : "Update") {
            Task {
              await submit()
            }
          }
          .disabled(!canSubmit)
        }
      }
    }
    .presentationDetents([.medium, .large])
  }

  private var isMismatched: Bool { !confirmation.isEmpty && !password.hasPrefix(confirmation) }

  private var canSubmit: Bool {
    !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
      && password.count >= 8
      && password == confirmation
      && !isSubmitting
  }

  private func submit() async {
    guard canSubmit else { return }
    isSubmitting = true
    errorMessage = nil
    do {
      try await service.reset(
        token: token.trimmingCharacters(in: .whitespacesAndNewlines),
        newPassword: password
      )
      dismiss()
    } catch {
      errorMessage = error.localizedDescription
    }
    isSubmitting = false
  }
}
