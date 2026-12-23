import SwiftUI

struct LiveNotificationsView: View {
  let dependencies: AppDependencies
  @StateObject private var viewModel: LiveNotificationsViewModel
  @State private var selectedVideo: LiveVideoItem?
  @State private var presentsSettings = false

  init(dependencies: AppDependencies) {
    self.dependencies = dependencies
    _viewModel = StateObject(
      wrappedValue: LiveNotificationsViewModel(
        service: dependencies.notificationsService,
        notificationCenter: dependencies.notificationCenter
      )
    )
  }

  var body: some View {
    content
      .liveRoutes()
      .navigationTitle("Notifications")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Menu {
            Button("Mark all read") {
              Task { await viewModel.markAllRead() }
            }
            .disabled(
              viewModel.unreadCount == 0 || viewModel.isMarkingRead
            )
            if dependencies.pushNotificationsEnabled {
              Button("Channel notifications") {
                presentsSettings = true
              }
            }
          } label: {
            Image(systemName: "ellipsis")
          }
          .tint(.primary)
          .accessibilityLabel("Notification actions")
          .accessibilityIdentifier("live.notifications.actions")
        }
      }
      .onChange(of: selectedVideo) { _, video in
        guard let video else { return }
        selectedVideo = nil
        dependencies.playbackCoordinator.open(video)
      }
      .navigationDestination(isPresented: $presentsSettings) {
        LiveNotificationSettingsView(dependencies: dependencies)
      }
      .task { await viewModel.prepare() }
      .alert("Notifications", isPresented: errorBinding) {
        Button("OK") { viewModel.dismissError() }
      } message: {
        Text(viewModel.errorMessage ?? "")
      }
      .accessibilityIdentifier("live.notifications.screen")
  }

  @ViewBuilder
  private var content: some View {
    switch viewModel.state {
    case .idle, .loading:
      TypeTypeSkeletonList(layout: .settings, count: 8)
    case let .failed(message):
      LivePageNotice.failure("Notifications unavailable", message: message) { Task { await viewModel.reload() } }
    case .loaded:
      loadedContent
    }
  }

  @ViewBuilder
  private var loadedContent: some View {
    if viewModel.items.isEmpty {
      LivePageNotice(.empty, title: "No notifications", message: Text("New videos from subscriptions appear here."))
    } else {
      let unread = viewModel.items.filter { !$0.read }
      ScrollView {
        LazyVStack(alignment: .leading, spacing: LiveSpace.regular) {
          if !unread.isEmpty { section("Not read yet", unread) }
          section(unread.isEmpty ? nil : "Earlier", viewModel.items.filter(\.read))
          LiveIncrementalLoadingTrigger(
            canLoadMore: viewModel.canLoadMore,
            isLoading: viewModel.isLoadingMore,
            hasFailed: viewModel.moreFailed,
            label: "Loading more notifications",
            identifier: "live.notifications.loading-more",
            retry: { Task { await viewModel.loadMore(retrying: true) } }
          ) {
            Task { await viewModel.loadMore() }
          }
        }
        .padding(.horizontal, LiveSpace.regular)
        .padding(.vertical, LiveSpace.tight)
      }
      .liveThemedPage()
      .refreshable { await viewModel.reload() }
    }
  }

  @ViewBuilder
  private func section(_ title: LocalizedStringKey?, _ items: [LiveNotification]) -> some View {
    if let title, !items.isEmpty { Text(title).livePageSectionTitle().padding(.top, LiveSpace.tight) }
    ForEach(items) { item in
      LiveNotificationRow(notification: item, deArrowStore: dependencies.deArrowStore) {
        selectedVideo = viewModel.markReadAndOpen(item)
      }
    }
  }

  private var errorBinding: Binding<Bool> {
    Binding(
      get: { viewModel.errorMessage != nil },
      set: { if !$0 { viewModel.dismissError() } }
    )
  }
}
