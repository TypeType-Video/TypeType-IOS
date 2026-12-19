import SwiftUI

// The section models live on LiveLibraryView: going from one layout to the other keeps what is already loaded.
extension LiveLibraryView {
  var stackLayout: some View {
    NavigationStack {
      LiveLibraryOverview(
        coordinator: coordinator,
        history: historyModel,
        sections: layout.visibleSections,
        count: count,
        onOpen: { section = $0 }
      )
      .navigationTitle("Library")
      .navigationBarTitleDisplayMode(.large)
      .toolbar {
        ToolbarItem(placement: .primaryAction) { editButton }
      }
      .navigationDestination(item: $section, destination: page)
    }
    .onChange(of: section) { _, opened in
      // The overview shows the whole history, not what was left in the search of its page.
      if opened == nil { historyModel.showEverything() }
    }
  }

  var splitLayout: some View {
    let shown = section ?? layout.visibleSections.first ?? .history
    return NavigationSplitView {
      List {
        LiveSection {
          ForEach(layout.visibleSections) { item in
            sidebarRow(item, isShown: item == shown)
          }
        }
      }
      .liveGroupedList()
      .navigationTitle("Library")
      .toolbar {
        ToolbarItem(placement: .primaryAction) { editButton }
      }
    } detail: {
      NavigationStack { page(shown) }
        .id(shown)
    }
    .liveThemedPage()
    .task {
      // Its first page carries the count shown in the sidebar.
      if layout.visibleSections.contains(.history) { await historyModel.prepare() }
    }
  }

  private func sidebarRow(_ item: LiveLibrarySection, isShown: Bool) -> some View {
    Button {
      section = item
    } label: {
      HStack(spacing: 12) {
        LiveSettingsIconTile(icon: item.systemImage, tint: item.tint)
        Text(item.title)
          .foregroundStyle(Color.primary)
        Spacer(minLength: 8)
        if let count = count(of: item) {
          Text(count, format: .number)
            .monospacedDigit()
            .foregroundStyle(Color.secondary)
        }
      }
      .accessibilityElement(children: .combine)
    }
    .listRowBackground(isShown ? palette.accent.opacity(0.16) : palette.rowBackground)
    .accessibilityAddTraits(isShown ? .isSelected : [])
    .accessibilityIdentifier("live.library.sidebar.\(item.rawValue)")
  }

  // Only what is already known: the server has no count to ask for, except the one that comes with the history.
  private func count(of section: LiveLibrarySection) -> Int? {
    let count: Int?
    switch section {
    case .history: count = historyModel.totalCount
    case .favorites: count = favoritesModel.state == .loaded ? favoritesModel.videos.count : nil
    case .watchLater: count = watchLaterModel.state == .loaded ? watchLaterModel.videos.count : nil
    case .playlists:
      count = playlistsModel.state == .loaded ? playlistsModel.playlists.count + playlistsModel.saved.count : nil
    case .downloads: count = downloadCenter.visibleRecords.count
    }
    return count.flatMap { $0 > 0 ? $0 : nil }
  }
}
