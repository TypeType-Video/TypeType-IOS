import SwiftUI

struct LiveAdminSessionsView: View {
  @StateObject private var viewModel: LiveAdminSessionsViewModel

  init(service: LiveAdminServiceProtocol) {
    _viewModel = StateObject(
      wrappedValue: LiveAdminSessionsViewModel(service: service)
    )
  }

  var body: some View {
    content
      .navigationTitle("Active sessions")
      .navigationBarTitleDisplayMode(.inline)
      .task { await viewModel.prepare() }
      .accessibilityIdentifier("live.admin.sessions")
  }

  @ViewBuilder
  private var content: some View {
    switch viewModel.state {
    case .idle, .loading:
      TypeTypeSkeletonList(layout: .settings, count: 8)
    case let .failed(message):
      LivePageNotice.failure("Sessions unavailable", message: message) { Task { await viewModel.reload() } }
    case .loaded:
      if viewModel.sessions.isEmpty {
        LivePageNotice(.empty, title: "No active sessions")
      } else {
        List {
          LiveSection {
            ForEach(viewModel.sessions) { LiveAdminSessionRow(session: $0) }
          }
        }
        .liveGroupedList()
        .refreshable { await viewModel.reload() }
      }
    }
  }
}
