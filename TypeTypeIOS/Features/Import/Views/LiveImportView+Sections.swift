import SwiftUI

extension LiveImportView {
  var typeTypeBackupSection: some View {
    LiveSection {
      LiveBackupCategoriesLink(categories: LiveTypeTypeBackupCategory.allCases, isOn: categoryBinding)
        .disabled(viewModel.isRunning)
      Button {
        Task { await viewModel.exportTypeTypeBackup() }
      } label: {
        if viewModel.isExportingBackup {
          HStack {
            Text("Export selected data")
            Spacer()
            ProgressView()
          }
        } else {
          LivePlayerOptionLabel("Export selected data", icon: "square.and.arrow.down")
        }
      }
      .tint(.primary)
      .disabled(!viewModel.canExportTypeTypeBackup)
      .accessibilityIdentifier("live.import.typetype.export")
      if let backup = viewModel.exportedBackupURL {
        ShareLink(item: backup, preview: SharePreview("TypeType backup", image: "externaldrive")) {
          LivePlayerOptionLabel("Share backup", icon: "square.and.arrow.up")
        }
        .tint(.primary)
      }
      if viewModel.isRestoringBackup {
        VStack(alignment: .leading, spacing: LiveSpace.tight) {
          ProgressView(value: viewModel.backupProgress)
          Text(Self.backupPhaseTitle(viewModel.backupPhase))
            .liveText(.detail)
            .foregroundStyle(.secondary)
          Button("Cancel restore", role: .destructive) {
            viewModel.cancelTypeTypeRestore()
          }
        }
      } else if viewModel.hasResumableRestore {
        VStack(alignment: .leading, spacing: LiveSpace.tight) {
          Text("An interrupted restore can be resumed.")
            .liveText(.detail)
            .foregroundStyle(.secondary)
          Button("Resume restore") {
            viewModel.resumeTypeTypeRestore()
          }
        }
      } else {
        Button {
          importsTypeTypeBackup = true
        } label: {
          LivePlayerOptionLabel("Restore TypeType backup", icon: "clock.arrow.circlepath")
        }
        .tint(.primary)
        .disabled(viewModel.isRunning)
      }
      if let summary = viewModel.typeTypeRestoreSummary {
        LabeledContent("Items restored", value: String(summary.total))
        ForEach(summary.restored.sorted(by: { $0.key < $1.key }), id: \.key) { item in
          LabeledContent(item.key, value: String(item.value))
        }
      }
    } header: { Text("TypeType backup").liveSectionHeader() } footer: {
      Text("Restore replaces matching data in this TypeType account. Export and restore use the selected categories.")
    }
  }

  private func categoryBinding(
    _ category: LiveTypeTypeBackupCategory
  ) -> Binding<Bool> {
    Binding(
      get: { viewModel.selectedBackupCategories.contains(category) },
      set: { _ in viewModel.toggleBackupCategory(category) }
    )
  }

  static func backupPhaseTitle(_ phase: LiveTypeTypeBackupPhase) -> String {
    switch phase {
    case .preparing: return String(localized: "Preparing backup")
    case .filtering: return String(localized: "Selecting categories")
    case .uploading: return String(localized: "Uploading restore")
    case .finalizing: return String(localized: "Finalizing restore")
    case .completed: return String(localized: "Restore complete")
    }
  }

  var pipePipeSection: some View {
    LiveSection {
      Picker("Timestamp handling", selection: $timeMode) {
        Text("Normalized").tag("normalized")
        Text("Raw").tag("raw")
      }
      .tint(.secondary)
      Button { importsPipePipe = true } label: { LivePlayerOptionLabel("Choose PipePipe backup ZIP", icon: "doc.badge.plus") }
        .tint(.primary)
      .disabled(viewModel.isRunning)
      if let result = viewModel.pipePipeResult {
        LivePipePipeImportSummary(result: result)
      }
    } header: { Text("PipePipe").liveSectionHeader() }
  }
}
