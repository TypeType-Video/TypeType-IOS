import SwiftUI

struct LiveSubscriptionsView: View {
  enum Destination: Hashable, Identifiable {
    case channels
    case groups
    case short(LiveVideoItem)

    var id: Self { self }
  }

  @ObservedObject var coordinator: RootCoordinator
  @StateObject var viewModel: LiveSubscriptionsViewModel
  @AppStorage("typetype.subscriptions.compact") var isCompact = false
  @Environment(\.liveOpenTab) var openTab
  @State var destination: Destination?
  @State var shortsFeed: LiveShortsFeed?
  @State var isPastHeading = false

  var dependencies: AppDependencies { coordinator.dependencies }

  init(coordinator: RootCoordinator) {
    self.coordinator = coordinator
    _viewModel = StateObject(
      wrappedValue: LiveSubscriptionsViewModel(
        service: coordinator.dependencies.subscriptionsService,
        settingsService: coordinator.dependencies.settingsService,
        watchProgress: coordinator.dependencies.watchProgress
      )
    )
  }

  var body: some View {
    NavigationStack {
      content
        .liveThemedPage()
        .liveRoutes()
        .liveClearsMiniPlayer()
        .livePageBar("Subscriptions", showsTitle: isPastHeading)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { viewMenu } }
        .navigationDestination(item: $destination, destination: page)
    }
    .task { await viewModel.prepare() }
    .accessibilityIdentifier("live.subscriptions.screen")
  }

  func open(_ video: LiveVideoItem) {
    guard viewModel.filter == .shorts else { return dependencies.playbackCoordinator.open(video) }
    shortsFeed = .subscribed(dependencies, shorts: viewModel.visibleVideos, nextPage: viewModel.nextPage)
    destination = .short(video)
  }

  @ViewBuilder private func page(_ destination: Destination) -> some View {
    switch destination {
    case .channels: LiveSubscribedChannelsView(viewModel: viewModel, dependencies: dependencies)
    case .groups: LiveSubscriptionGroupsView(viewModel: viewModel)
    case let .short(video):
      if let shortsFeed { LiveShortsView(feed: shortsFeed, start: video, dependencies: dependencies) }
    }
  }

  @ViewBuilder private var content: some View {
    switch viewModel.state {
    case .idle, .loading:
      if let wait = viewModel.feedWait {
        LiveSubscriptionsWaiting(wait: wait, channels: viewModel.channels)
      } else {
        TypeTypeSkeletonList(layout: isCompact ? .rows : .cards) { Task { await viewModel.reload() } }
          .frame(maxWidth: .infinity, maxHeight: .infinity)
      }
    case let .failed(message):
      LiveHeadedNotice(refresh: { await viewModel.reload() }) {
        LivePageHeading(title: "Subscriptions", hasChoices: false, isPast: $isPastHeading) { EmptyView() }
      } notice: {
        LivePageNotice.failure("Subscriptions unavailable", message: message) { Task { await viewModel.reload() } }
      }
    case .loaded:
      feed
    }
  }

  private var viewMenu: some View {
    Menu {
      Picker("Layout", selection: $isCompact.animation(LiveMotion.natural.current)) {
        Label("Large cards", systemImage: "rectangle.grid.1x2").tag(false)
        Label("Compact list", systemImage: "list.bullet").tag(true)
      }
      if let hides = viewModel.hidesWatched {
        Toggle("Hide watched videos", systemImage: "eye.slash", isOn: Binding(get: { hides }, set: { value in
          Task { await viewModel.setHidesWatched(value) }
        }))
        .accessibilityIdentifier("live.subscriptions.watched")
      }
      Section {
        Button("All channels", systemImage: "person.2") { destination = .channels }
        Button("Manage subscription groups", systemImage: "square.stack.3d.up") { destination = .groups }
          .accessibilityIdentifier("live.subscriptions.groups")
      }
    } label: {
      Image(systemName: isCompact ? "list.bullet" : "rectangle.grid.1x2")
    }
    .foregroundStyle(.primary)
    .disabled(!viewModel.isUsable)
    .accessibilityLabel("View options")
    .accessibilityIdentifier("live.subscriptions.options")
  }
}
