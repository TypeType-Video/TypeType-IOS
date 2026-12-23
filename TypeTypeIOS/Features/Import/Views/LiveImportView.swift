import SwiftUI
import UniformTypeIdentifiers

struct LiveImportView: View {
  @StateObject var viewModel: LiveImportViewModel
  @State var importsPipePipe = false
  @State var importsYouTube = false
  @State var importsTypeTypeBackup = false
  @State var timeMode = "normalized"

  init(service: LiveImportServiceProtocol) {
    _viewModel = StateObject(
      wrappedValue: LiveImportViewModel(service: service)
    )
  }

  var body: some View {
    List {
      youTubeSection
      pipePipeSection
      typeTypeBackupSection
    }
      .liveGroupedList()
    .navigationTitle("From another app")
    .navigationBarTitleDisplayMode(.inline)
    .fileImporter(
      isPresented: $importsPipePipe,
      allowedContentTypes: [.zip],
      allowsMultipleSelection: false
    ) { result in
      guard case let .success(urls) = result,
        let url = urls.first else { return }
      Task {
        await viewModel.restorePipePipe(url: url, timeMode: timeMode)
      }
    }
    .fileImporter(
      isPresented: $importsTypeTypeBackup,
      allowedContentTypes: [.json],
      allowsMultipleSelection: false
    ) { result in
      guard case let .success(urls) = result,
        let url = urls.first else { return }
      Task {
        await viewModel.restoreTypeTypeBackup(url: url)
      }
    }
    .fileImporter(
      isPresented: $importsYouTube,
      allowedContentTypes: [.zip],
      allowsMultipleSelection: true
    ) { result in
      guard case let .success(urls) = result else { return }
      viewModel.queueYouTube(urls: urls)
    }
    .alert("Import", isPresented: errorBinding) {
      Button("OK") { viewModel.dismissError() }
    } message: {
      Text(viewModel.errorMessage ?? "")
    }
    .task {
      viewModel.loadResumableRestore()
    }
    .accessibilityIdentifier("live.import.screen")
  }

  var errorBinding: Binding<Bool> {
    Binding(
      get: { viewModel.errorMessage != nil },
      set: { if !$0 { viewModel.dismissError() } }
    )
  }

}
