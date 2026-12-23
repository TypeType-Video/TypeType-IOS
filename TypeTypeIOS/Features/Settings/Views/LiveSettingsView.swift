import SwiftUI

struct LiveSettingsView: View {
  @StateObject var viewModel: LiveSettingsViewModel
  @ObservedObject var coordinator: RootCoordinator
  @ObservedObject var preferences: LiveAppPreferencesStore
  @ObservedObject private var playbackCoordinator: LivePlaybackCoordinator
  @State private var query = ""

  init(coordinator: RootCoordinator) {
    self.coordinator = coordinator
    _preferences = ObservedObject(wrappedValue: coordinator.dependencies.appPreferences)
    let playbackCoordinator = coordinator.dependencies.playbackCoordinator
    self.playbackCoordinator = playbackCoordinator
    _viewModel = StateObject(wrappedValue: Self.makeViewModel(for: coordinator))
  }

  @MainActor
  static func makeViewModel(for coordinator: RootCoordinator) -> LiveSettingsViewModel {
    let dependencies = coordinator.dependencies
    let playbackCoordinator = dependencies.playbackCoordinator
    return LiveSettingsViewModel(
      service: dependencies.settingsService,
      serviceSelection: dependencies.serviceSelection,
      deArrowStore: dependencies.deArrowStore,
      connectivity: dependencies.connectivityMonitor,
      onSaved: { playbackCoordinator.applySettings($0) }
    )
  }

  var body: some View {
    content
      .navigationTitle("Settings")
      .navigationBarTitleDisplayMode(.inline)
      .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text("Search settings"))
      .task { await viewModel.prepare() }
      .accessibilityIdentifier("live.settings.screen")
  }

  @ViewBuilder
  private var content: some View {
    switch viewModel.state {
    case .idle, .loading:
      TypeTypeSkeletonList(layout: .settings, count: 9)
    case let .failed(message):
      LivePageNotice.failure("Settings unavailable", message: message) { Task { await viewModel.reload() } }
    case .loaded:
      if query.trimmingCharacters(in: .whitespaces).isEmpty {
        settingsList
      } else {
        LiveSettingsSearchResults(
          results: LiveSettingsSearchIndex.search(query, in: LiveSettingsSearchIndex.entries(pages: coordinator.settingsGroups.flatMap(\.pages))),
          coordinator: coordinator, viewModel: viewModel, preferences: preferences
        )
      }
    }
  }

  private var settingsList: some View {
    List {
      LiveSection {
        LiveSettingsAccountCard(coordinator: coordinator)
      }
      ForEach(coordinator.settingsGroups) { group in
        LiveSection { rows(group.pages) } header: { Text(LocalizedStringKey(group.title)).liveSectionHeader() }
      }
    }
    .contentMargins(.top, 8, for: .scrollContent)
    .liveGroupedList()
    .tint(preferences.preferences.accent)
  }

  private func rows(_ pages: [LiveSettingsPage]) -> some View {
    ForEach(pages) { page in
      NavigationLink {
        LiveSettingsDestination(page: page, coordinator: coordinator, viewModel: viewModel, preferences: preferences)
      } label: {
        LiveSettingsPageLabel(page: page, downloads: coordinator.dependencies.downloadCenter)
      }
    }
  }
}
