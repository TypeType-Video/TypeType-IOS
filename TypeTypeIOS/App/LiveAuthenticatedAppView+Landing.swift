import Foundation

enum LiveAuthenticatedTab: String, Codable {
  case home
  case subscriptions
  case twitch
  case library
  case search
}

extension LiveAuthenticatedAppView {
  @MainActor
  func applyDefaultLandingPage() async {
    guard !didApplyDefaultLandingPage else { return }
    didApplyDefaultLandingPage = true
    guard let settings = try? await coordinator.dependencies
      .settingsService.settings()
    else {
      return
    }
    coordinator.dependencies.playbackCoordinator.applySettings(settings)
    coordinator.dependencies.watchProgress.thresholdPercent = settings.watchedThresholdPercent ?? 0
    // The person came back to where they were, or has already moved while the settings were loading.
    guard !restoredLastPage, coordinator.selectedTab == .home else { return }
    switch settings.defaultLandingPage {
    case "subscriptions":
      selectedTab.wrappedValue = .subscriptions
    case "history":
      openLibrary(.history)
    case "playlists":
      openLibrary(.playlists)
    case "watch-later":
      openLibrary(.watchLater)
    case "favorites":
      openLibrary(.favorites)
    case "downloads":
      openLibrary(.downloads)
    default:
      break
    }
  }

  func restoreLastPage() {
    guard !didApplyDefaultLandingPage, let place = LiveLastPlace.recent(for: coordinator.identityScopeID) else { return }
    restoredLastPage = true
    librarySection = place.librarySection.flatMap(libraryLayout.opening)
    coordinator.selectedTab = place.tab
  }

  // An empty search would come back with its keyboard over the tabs.
  func rememberPage() {
    guard coordinator.selectedTab != .search else { return }
    LiveLastPlace(
      tab: coordinator.selectedTab, librarySection: librarySection, account: coordinator.identityScopeID, date: .now
    ).save()
  }

  private func openLibrary(_ section: LiveLibrarySection) {
    librarySection = libraryLayout.opening(section)
    selectedTab.wrappedValue = .library
  }
}
