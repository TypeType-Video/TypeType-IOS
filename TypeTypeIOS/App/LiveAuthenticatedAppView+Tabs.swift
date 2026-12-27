import SwiftUI

extension LiveAuthenticatedAppView {
  var tabs: some View {
    Group {
      if #available(iOS 18.0, *) {
        modernTabs
      } else {
        legacyTabs
      }
    }
    // Full-bleed page background: without it the area under the floating tab bar shows the window's black.
    .background(LiveThemeBackground().ignoresSafeArea())
    .toolbarBackground(palette.background, for: .tabBar)
    // A sidebar tints every icon, not only the one that is open.
    .tint(horizontalSizeClass == .regular ? Color.primary : palette.accent)
    .background {
      if playbackCoordinator.presentation != .expanded { shortcuts }
    }
  }

  private var shortcuts: some View {
    LiveTabShortcuts(
      tabs: [("Home", .home), ("Subscriptions", .subscriptions)] + (twitchService == nil ? [] : [("Live", .twitch)])
        + [("Library", .library), ("Search", .search)],
      onOpen: { coordinator.selectedTab = $0 },
      onSearch: {
        coordinator.selectedTab = .search
        coordinator.handleTabReselection(.search)
      }
    )
  }

  @available(iOS 18.0, *)
  private var modernTabs: some View {
    TabView(selection: selectedTab) {
      Tab(value: LiveAuthenticatedTab.home) {
        homeTab
      } label: {
        tabLabel("Home", symbol: "house", tab: .home)
      }
      Tab(value: LiveAuthenticatedTab.subscriptions) {
        subscriptionsTab
      } label: {
        tabLabel("Subscriptions", symbol: "play.square.stack", tab: .subscriptions)
      }
      if let twitchService {
        Tab(value: LiveAuthenticatedTab.twitch) {
          twitchTab(twitchService)
        } label: {
          tabLabel("Live", symbol: "dot.radiowaves.left.and.right", tab: .twitch)
        }
      }
      Tab(value: LiveAuthenticatedTab.library) {
        libraryTab
      } label: {
        tabLabel("Library", symbol: "rectangle.stack.badge.play", tab: .library)
      }
      .badge(downloadCenter.activeCount)
      Tab(value: LiveAuthenticatedTab.search) {
        searchTab
      } label: {
        tabLabel("Search", symbol: "magnifyingglass", tab: .search)
      }
    }
    // An iPad can turn its tabs into a sidebar; an iPhone keeps them at the bottom.
    .tabViewStyle(.sidebarAdaptable)
  }

  // The sidebar of an iPad gives every icon the same tint: the open page can only stand out with a drawn color.
  private func tabLabel(_ title: LocalizedStringKey, symbol: String, tab: LiveAuthenticatedTab) -> some View {
    Label {
      Text(title)
    } icon: {
      if horizontalSizeClass == .regular, let image = UIImage(systemName: symbol) {
        let color = coordinator.selectedTab == tab ? UIColor(palette.accent) : .label
        Image(uiImage: image.withTintColor(color, renderingMode: .alwaysOriginal))
      } else {
        Image(systemName: symbol)
      }
    }
  }

  private var legacyTabs: some View {
    TabView(selection: selectedTab) {
      homeTab
        .tabItem { Label("Home", systemImage: "house") }
        .tag(LiveAuthenticatedTab.home)
      subscriptionsTab
        .tabItem { Label("Subscriptions", systemImage: "play.square.stack") }
        .tag(LiveAuthenticatedTab.subscriptions)
      if let twitchService {
        twitchTab(twitchService)
          .tabItem { Label("Live", systemImage: "dot.radiowaves.left.and.right") }
          .tag(LiveAuthenticatedTab.twitch)
      }
      libraryTab
        .tabItem { Label("Library", systemImage: "rectangle.stack.badge.play") }
        .badge(downloadCenter.activeCount)
        .tag(LiveAuthenticatedTab.library)
      searchTab
        .tabItem { Label("Search", systemImage: "magnifyingglass") }
        .tag(LiveAuthenticatedTab.search)
    }
  }

  private var twitchService: LiveTwitchServiceProtocol? {
    coordinator.dependencies.twitchEnabled ? coordinator.dependencies.twitchService : nil
  }

  private var twitchAccountService: LiveTwitchAccountServiceProtocol? {
    coordinator.currentUser == nil || twitchService == nil ? nil : coordinator.dependencies.twitchAccountService
  }

  // The bar of the player stands on the tab bar, whose height only a page inside the tabs can tell.
  private func onStage(_ page: some View) -> some View {
    page
      .tint(.primary)
      .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.bottom } action: { height in
        if height > 0 { tabBarHeight = height }
      }
  }

  private func twitchTab(_ service: LiveTwitchServiceProtocol) -> some View {
    onStage(
      LiveTwitchView(
        service: service,
        history: coordinator.dependencies.hasPersistentAccount ? coordinator.dependencies.historyService : nil,
        isWatching: playbackCoordinator.presentation == .expanded
      )
    )
      .environment(\.liveTwitchPlay) { playbackCoordinator.open($0) }
      .environment(\.liveTwitchAccount, twitchAccountService)
  }

  private var homeTab: some View {
    onStage(LiveHomeView(coordinator: coordinator))
  }

  private var subscriptionsTab: some View {
    onStage(LiveSubscriptionsView(coordinator: coordinator))
  }

  private var libraryTab: some View {
    onStage(LiveLibraryView(coordinator: coordinator, section: $librarySection))
  }

  private var searchTab: some View {
    onStage(LiveSearchView(coordinator: coordinator))
  }
}
