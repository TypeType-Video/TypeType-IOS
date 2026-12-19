import SwiftUI

struct LiveSponsorBlockIdentitySection: View {
  let service: LiveSponsorBlockServiceProtocol
  @Binding var saved: String
  @State private var text: String
  @State private var isShown = false
  @State private var isSaving = false
  @State private var error: String?

  init(service: LiveSponsorBlockServiceProtocol, saved: Binding<String>) {
    self.service = service
    _saved = saved
    _text = State(initialValue: saved.wrappedValue)
  }

  var body: some View {
    LiveSection {
      HStack {
        if isShown {
          TextField("Private ID", text: $text, axis: .vertical)
            .font(.callout.monospaced())
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        } else {
          Text(verbatim: String(repeating: "•", count: 12))
            .accessibilityLabel("Private ID, hidden")
          Spacer()
          Button("Show") { isShown = true }
        }
      }
      if isChanged {
        Button("Save", action: save).disabled(!isValid || isSaving)
      }
    } header: {
      Text("SponsorBlock private ID").liveSectionHeader()
    } footer: {
      footer.liveSettingsFooter()
    }
  }

  private var footer: Text {
    if let error { return Text(verbatim: error) }
    if isChanged, !isValid { return Text("Use 30 characters or more: letters, digits, - and _.") }
    return Text("Signs the segments and votes you send. Paste the one of the official extension to keep your history. Never share it.")
  }

  private var entered: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
  private var isChanged: Bool { entered != saved }
  private var isValid: Bool { LiveSponsorBlockService.isValidIdentity(entered) }

  private func save() {
    isSaving = true
    error = nil
    Task {
      defer { isSaving = false }
      do {
        let known = try await service.saveIdentity(entered)
        saved = known
        text = known
        isShown = false
      } catch {
        self.error = error.localizedDescription
      }
    }
  }
}
