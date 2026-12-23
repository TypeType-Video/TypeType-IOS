import SwiftUI

struct LiveAdminBugReportsView: View {
  let service: LiveBugReportsServiceProtocol
  let canCreateGitHubIssue: Bool
  @StateObject private var viewModel: LiveAdminBugReportsViewModel
  @State private var selected: LiveAdminBugReport?

  init(
    service: LiveBugReportsServiceProtocol,
    canCreateGitHubIssue: Bool
  ) {
    self.service = service
    self.canCreateGitHubIssue = canCreateGitHubIssue
    _viewModel = StateObject(
      wrappedValue: LiveAdminBugReportsViewModel(service: service)
    )
  }

  var body: some View {
    content
    .navigationTitle("Bug reports")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar { ToolbarItem(placement: .topBarTrailing) { filters } }
    .navigationDestination(item: $selected) { report in
      LiveAdminBugReportView(
        report: report,
        service: service,
        canCreateGitHubIssue: canCreateGitHubIssue
      )
    }
    .task { await viewModel.prepare() }
  }

  private var filters: some View {
    Menu {
      Picker("Status", selection: $viewModel.status) {
        Text("All statuses").tag("")
        ForEach(LiveBugReportWords.statuses, id: \.self) { Text(LiveBugReportWords.status($0)).tag($0) }
      }
      Picker("Category", selection: $viewModel.category) {
        Text("All categories").tag("")
        ForEach(LiveBugReportWords.categories, id: \.self) { Text(LiveBugReportWords.category($0)).tag($0) }
      }
    } label: {
      Image(systemName: "line.3.horizontal.decrease")
        .symbolVariant(viewModel.status.isEmpty && viewModel.category.isEmpty ? .none : .circle.fill)
    }
    .pickerStyle(.menu)
    .accessibilityLabel("Filters")
    .onChange(of: [viewModel.status, viewModel.category]) { Task { await viewModel.reload() } }
  }

  @ViewBuilder
  private var content: some View {
    switch viewModel.state {
    case .idle, .loading:
      TypeTypeSkeletonList(layout: .settings, count: 6)
    case let .failed(message):
      LivePageNotice.failure("Reports unavailable", message: message) { Task { await viewModel.reload() } }
    case .loaded:
      List {
        LiveSection {
          ForEach(viewModel.reports) { report in
            LiveAdminLinkRow(action: { selected = report }) { LiveAdminBugReportRow(report: report) }
          }
          LiveIncrementalLoadingTrigger(
            canLoadMore: viewModel.canLoadMore,
            isLoading: viewModel.isLoadingMore,
            label: "Loading more reports",
            identifier: "live.admin.reports.loading-more"
          ) {
            Task { await viewModel.loadMore() }
          }
        } header: { Text("\(viewModel.total) reports").liveSectionHeader() }
      }
      .liveGroupedList()
      .refreshable { await viewModel.reload() }
    }
  }
}
