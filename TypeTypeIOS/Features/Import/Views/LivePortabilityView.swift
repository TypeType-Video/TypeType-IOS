import SwiftUI
import UniformTypeIdentifiers

struct LivePortabilityView: View {
  let importService: LiveImportServiceProtocol
  @StateObject var viewModel: LivePortabilityViewModel
  @State var showsFilePicker = false
  @State var autoSharedJobID: String?

  init(
    service: LivePortabilityServiceProtocol,
    importService: LiveImportServiceProtocol
  ) {
    _viewModel = StateObject(
      wrappedValue: LivePortabilityViewModel(service: service)
    )
    self.importService = importService
  }

  var body: some View {
    Form {
      modeSection
      if jobActive {
        jobSection
      } else {
        setupSection
      }
    }
      .liveGroupedList()
    .navigationTitle("Data and backups")
    .navigationBarTitleDisplayMode(.inline)
    .task { await viewModel.prepare() }
    .fileImporter(
      isPresented: $showsFilePicker,
      allowedContentTypes: [.data],
      allowsMultipleSelection: false
    ) { result in
      if case let .success(urls) = result, let url = urls.first {
        viewModel.selectFile(url)
      }
    }
    .onChange(of: viewModel.job?.state) { _, state in
      guard state == .completed,
        let job = viewModel.job,
        job.kind == .export,
        autoSharedJobID != job.id
      else { return }
      autoSharedJobID = job.id
      Task {
        await viewModel.prepareDownload(kind: .artifact)
        if let url = viewModel.shareURL {
          LiveSystemSharePresenter.present(url)
        }
      }
    }
    .alert("Data and backups", isPresented: errorBinding) {
      Button("OK") { viewModel.errorMessage = nil }
    } message: {
      Text(viewModel.errorMessage ?? "")
    }
  }

  var jobActive: Bool {
    viewModel.job != nil
  }

  // One question first: bring data in, or take a copy out.
  private var modeSection: some View {
    Section {
      VStack(alignment: .leading, spacing: LiveSpace.small) {
        Picker("Direction", selection: modeBinding) {
          ForEach(LivePortabilityViewModel.Mode.allCases) { mode in
            Text(LocalizedStringKey(mode.title)).tag(mode)
          }
        }
        .pickerStyle(.segmented)
        Text(viewModel.mode == .import
          ? "Brings your subscriptions, playlists and history here from a file."
          : "Makes a file with your data, to keep or to use elsewhere.")
          .liveText(.detail)
          .foregroundStyle(.secondary)
      }
      .liveBareRow()
    }
  }

  var otherAppsSection: some View {
    LiveSection {
      NavigationLink {
        LiveImportView(service: importService)
      } label: {
        LiveSettingText(title: "From another app", detail: "PipePipe, YouTube Takeout, TypeType backups")
      }
      .accessibilityIdentifier("live.data.import")
    }
  }

  private var errorBinding: Binding<Bool> {
    Binding(
      get: { viewModel.errorMessage != nil },
      set: { if !$0 { viewModel.errorMessage = nil } }
    )
  }

}
