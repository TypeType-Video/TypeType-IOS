import SwiftUI

extension LivePortabilityView {
  @ViewBuilder
  var setupSection: some View {
    if viewModel.mode == .import { otherAppsSection }
    LiveSection {
      if viewModel.state == .loadingFormats {
        HStack {
          Text("Loading formats")
          Spacer()
          ProgressView()
        }
      } else if viewModel.selectedFormat != nil {
        Picker(viewModel.mode == .export ? "Made for" : "Comes from", selection: formatBinding) {
          ForEach(viewModel.formats) { format in
            Text(portabilityFormatTitle(format.format)).tag(format)
          }
        }
        .tint(.secondary)
      }
      if !viewModel.activeCategories.isEmpty {
        LiveBackupCategoriesLink(categories: viewModel.activeCategories, isOn: categoryBinding)
      }
    }

    actionSection
  }

  @ViewBuilder
  var actionSection: some View {
    if viewModel.mode == .import {
      LiveSection {
        Button { showsFilePicker = true } label: {
          LivePlayerOptionLabel(viewModel.selectedFileName == nil ? "Choose a backup file" : "Choose another backup", icon: "doc")
        }
        .tint(.primary)
        if let name = viewModel.selectedFileName {
          LabeledContent("Selected", value: name)
        }
      } header: { Text("Backup file").liveSectionHeader() }
    }

    Section {
      Button {
        Task { await viewModel.start() }
      } label: {
        Group {
          if viewModel.isStartingJob {
            ProgressView()
          } else {
            Text(viewModel.mode == .export ? "Make the file" : "Read the file")
          }
        }
        .frame(maxWidth: .infinity)
      }
      .liveProminentButton()
      .disabled(!viewModel.canStart)
      .liveBareRow()
    }
  }

  var modeBinding: Binding<LivePortabilityViewModel.Mode> {
    Binding(
      get: { viewModel.mode },
      set: { mode in Task { await viewModel.selectMode(mode) } }
    )
  }

  var formatBinding: Binding<LivePortabilityFormat> {
    Binding(
      get: { viewModel.selectedFormat ?? viewModel.formats.first! },
      set: viewModel.selectFormat
    )
  }

  var policyBinding: Binding<Bool> {
    Binding(
      get: { viewModel.duplicatePolicy == .skip },
      set: {
        viewModel.duplicatePolicy = $0 ? .skip : .replace
      }
    )
  }

  func categoryBinding(
    _ category: LiveTypeTypeBackupCategory
  ) -> Binding<Bool> {
    Binding(
      get: { viewModel.selectedCategories.contains(category.rawValue) },
      set: { _ in viewModel.toggle(category) }
    )
  }
}
