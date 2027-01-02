import SwiftUI

// The section models live on LiveLibraryView: going from one layout to the other keeps what is already loaded.
extension LiveLibraryView {
  var stackLayout: some View {
    NavigationStack {
      LiveLibraryOverview(
        dependencies: coordinator.dependencies,
        history: historyModel,
        sections: layout.visibleSections,
        count: count,
        isPastHeading: $isPastHeading,
        onOpen: { section = $0 }
      )
      .liveRoutes()
      .liveClearsMiniPlayer()
      .livePageBar("Library", showsTitle: isPastHeading)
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

  var pagerLayout: some View {
    let shown = Binding { section ?? layout.visibleSections.first ?? .history } set: { section = $0 }
    return NavigationStack {
      LiveLibraryPager(sections: layout.visibleSections, section: shown, count: count) { item in
        // One host takes the routes for every page, or each of them would open the same channel.
        sectionContent(item).environment(\.liveRouting, nil)
      }
      .liveRoutes()
      .liveClearsMiniPlayer()
      .liveThemedPage()
      .navigationTitle("Library")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) { editButton }
        ToolbarItem(placement: .primaryAction) { action(for: shown.wrappedValue) }
      }
    }
  }

  var splitLayout: some View {
    let shown = section ?? layout.visibleSections.first ?? .history
    // One bar for both columns: those of a split view would be drawn over the tabs at the top of an iPad.
    return NavigationStack {
      HStack(spacing: 0) {
        sidebar(shown).frame(width: 320)
        sectionContent(shown)
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .id(shown)
      }
      .liveThemedPage()
      .livePageBar("Library", showsTitle: true)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) { editButton }
        ToolbarItem(placement: .primaryAction) { action(for: shown) }
      }
    }
    .task {
      // Its first page carries the count shown in the sidebar.
      if layout.visibleSections.contains(.history) { await historyModel.prepare() }
    }
  }

  private func sidebar(_ shown: LiveLibrarySection) -> some View {
    List {
      LiveSection {
        ForEach(layout.visibleSections) { item in
          sidebarRow(item, isShown: item == shown)
        }
      }
    }
    .liveGroupedList()
  }

  private func sidebarRow(_ item: LiveLibrarySection, isShown: Bool) -> some View {
    Button {
      section = item
    } label: {
      HStack(spacing: LiveSpace.small) {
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
    .listRowBackground(isShown ? palette.elevatedSurface : palette.rowBackground)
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
