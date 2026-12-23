import SwiftUI

struct LiveAccountPluginFieldRow: View {
  let plugin: LiveAccountPlugin
  let field: LiveAccountPlugin.Field
  @ObservedObject var model: LiveAccountPluginsModel
  @State private var text = ""

  var body: some View {
    switch field.kind {
    case .bool:
      Toggle(isOn: Binding(
        get: { plugin.value(of: field) == .bool(true) },
        set: { value in save(.bool(value)) }
      )) { label }
      .disabled(model.isSaving)
    case .secret:
      secret
    case .text:
      VStack(alignment: .leading, spacing: LiveSpace.tight) {
        label
        input(TextField(text: $text) { Text(verbatim: field.label) })
          .onAppear { text = saved }
          .onChange(of: saved) { _, value in text = value }
          .onChange(of: text) { _, value in if value.count > 500 { text = String(value.prefix(500)) } }
        saveButton(enabled: text != saved) {
          save(text.trimmingCharacters(in: .whitespaces).isEmpty ? .none : .text(text))
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
      }
    }
  }

  // A secret never comes back from the server: the field only knows whether one is stored, and stays empty.
  private var secret: some View {
    VStack(alignment: .leading, spacing: LiveSpace.tight) {
      label
      input(SecureField(text: $text, prompt: stored ? Text("Saved, type to replace it") : nil) { Text(verbatim: field.label) })
        .textContentType(.oneTimeCode)
        .disabled(!plugin.canStoreSecrets)
        .onChange(of: text) { _, value in if value.count > 4_096 { text = String(value.prefix(4_096)) } }
      ViewThatFits(in: .horizontal) {
        HStack(spacing: LiveSpace.wide) { secretButtons }
        VStack(alignment: .trailing, spacing: LiveSpace.small) { secretButtons }
      }
      .frame(maxWidth: .infinity, alignment: .trailing)
      if !plugin.canStoreSecrets {
        Text(verbatim: LiveAccountPluginsModel.secretsUnavailable).liveText(.detail)
      }
    }
  }

  @ViewBuilder private var secretButtons: some View {
    if stored {
      Button("Clear") { save(.none) }
        .buttonStyle(.borderless)
        .disabled(model.isSaving)
        .accessibilityHint(Text("Deletes the saved value of \(field.label)"))
    }
    saveButton(enabled: plugin.canStoreSecrets && !text.isEmpty) {
      save(.text(text))
      text = ""
    }
  }

  private var label: some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(verbatim: field.label)
      if let description = field.description, !description.isEmpty {
        Text(verbatim: description).liveText(.detail).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
      }
    }
  }

  private var saved: String { plugin.value(of: field)?.text ?? "" }
  private var stored: Bool { plugin.storesSecret(field) }

  private func input(_ view: some View) -> some View {
    view
      .autocorrectionDisabled()
      .textInputAutocapitalization(.never)
      .padding(.horizontal, LiveSpace.small)
      .frame(minHeight: 44)
      .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous))
  }

  private func saveButton(enabled: Bool, action: @escaping () -> Void) -> some View {
    Button("Save", action: action)
      .buttonStyle(.borderless)
      .disabled(model.isSaving || !enabled)
      .accessibilityHint(Text(verbatim: field.label))
  }

  private func save(_ value: LivePluginValue) {
    Task { await model.set(value, for: field, of: plugin) }
  }
}
