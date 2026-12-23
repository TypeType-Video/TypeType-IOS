import SwiftUI

struct LiveReportIssueView: View {
  @StateObject private var viewModel: LiveReportIssueViewModel

  init(
    service: LiveBugReportsServiceProtocol,
    videoURL: String = ""
  ) {
    _viewModel = StateObject(
      wrappedValue: LiveReportIssueViewModel(
        service: service,
        videoURL: videoURL
      )
    )
  }

  var body: some View {
    Form {
      if let created = viewModel.created {
        Section {
          LivePageNotice(.done, title: "Report submitted", message: Text("Reference \(created.id) · \(created.status)"))
        }
      } else {
        LiveSection {
          Picker("Category", selection: $viewModel.category) {
            Text("Player").tag("player")
            Text("Audio language").tag("audio_language")
            Text("Subtitles").tag("subtitles")
            Text("Interface").tag("ui")
            Text("Functionality").tag("functionality")
          }
          .tint(.secondary)
          TextField(
            "Describe what happened",
            text: $viewModel.description,
            axis: .vertical
          )
          .lineLimit(5...12)
          TextField(
            "Related video URL (optional)",
            text: $viewModel.videoURL
          )
          .keyboardType(.URL)
          .textInputAutocapitalization(.never)
        } footer: {
          Text("Say what you did and what you saw: 20 characters at least.").liveSettingsFooter()
        }
        Section {
          Button {
            Task { await viewModel.submit() }
          } label: {
            if viewModel.isSubmitting {
              ProgressView().frame(maxWidth: .infinity)
            } else {
              Text("Submit report").frame(maxWidth: .infinity)
            }
          }
          .liveProminentButton()
          .liveBareRow()
          .disabled(
            viewModel.description
              .trimmingCharacters(in: .whitespacesAndNewlines)
              .count < 20
              || viewModel.isSubmitting
          )
        }
      }
    }
      .liveGroupedList()
    .navigationTitle("Report a problem")
    .navigationBarTitleDisplayMode(.inline)
    .alert("Bug report", isPresented: errorBinding) {
      Button("OK") { viewModel.dismissError() }
    } message: {
      Text(viewModel.errorMessage ?? "")
    }
    .accessibilityIdentifier("live.bug-report.create")
  }

  private var errorBinding: Binding<Bool> {
    Binding(
      get: { viewModel.errorMessage != nil },
      set: { if !$0 { viewModel.dismissError() } }
    )
  }
}
