import SwiftUI

struct LiveLibraryView: View {
  @Environment(\.themePalette) var palette
  @Environment(\.horizontalSizeClass) private var sizeClass
  @EnvironmentObject var layout: LiveLibraryLayoutStore
  @ObservedObject var coordinator: RootCoordinator
  @ObservedObject var downloadCenter: LiveDownloadCenter
  // Nil on the overview.
  @Binding var section: LiveLibrarySection?
  @StateObject var historyModel: LiveHistoryViewModel
  @StateObject var favoritesModel: LiveCollectionViewModel
  @StateObject var watchLaterModel: LiveCollectionViewModel
  @StateObject var playlistsModel: LivePlaylistsViewModel
  @AppStorage(LiveLibraryStyle.storageKey) var style = LiveLibraryStyle.standard
  @State var isPastHeading = false
  @State var historyConfirmsClear = false
  @State var createsPlaylist = false
  @State var editsSections = false

  init(coordinator: RootCoordinator, section: Binding<LiveLibrarySection?>) {
    self.coordinator = coordinator
    let dependencies = coordinator.dependencies
    downloadCenter = dependencies.downloadCenter
    _section = section
    _historyModel = StateObject(
      wrappedValue: LiveHistoryViewModel(
        service: dependencies.historyService,
        watchProgress: dependencies.watchProgress
      )
    )
    _favoritesModel = StateObject(
      wrappedValue: LiveCollectionViewModel(
        kind: .favorites,
        service: dependencies.libraryService,
        reactions: dependencies.videoReactions
      )
    )
    _watchLaterModel = StateObject(
      wrappedValue: LiveCollectionViewModel(
        kind: .watchLater,
        service: dependencies.libraryService
      )
    )
    _playlistsModel = StateObject(
      wrappedValue: LivePlaylistsViewModel(
        playlistsService: dependencies.playlistsService,
        libraryService: dependencies.libraryService,
        reactions: dependencies.videoReactions
      )
    )
  }

  var body: some View {
    Group {
      if sizeClass == .regular {
        splitLayout
      } else {
        switch style {
        case .overview: stackLayout
        case .strip: pagerLayout
        }
      }
    }
    .onChange(of: style) { _, chosen in
      if chosen == .overview { section = nil }
    }
    .sheet(isPresented: $editsSections) {
      LiveLibraryLayoutSheet(
        detents: sizeClass == .regular ? [.large] : [.fraction(0.7), .large], offersStyles: sizeClass != .regular
      )
    }
    .accessibilityIdentifier("live.library.screen")
  }

  var editButton: some View {
    Button { editsSections = true } label: { Image(systemName: "slider.horizontal.3") }
      .tint(.primary)
      .accessibilityLabel("Edit Library sections")
      .accessibilityIdentifier("live.library.edit")
  }

  func page(_ section: LiveLibrarySection) -> some View {
    sectionContent(section)
      .liveThemedPage()
      .navigationTitle(section.title)
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .primaryAction) { action(for: section) }
      }
  }

  @ViewBuilder
  func sectionContent(_ section: LiveLibrarySection) -> some View {
    switch section {
    case .history:
      LiveHistoryView(dependencies: coordinator.dependencies, viewModel: historyModel)
    case .favorites:
      LiveCollectionView(viewModel: favoritesModel, dependencies: coordinator.dependencies)
    case .watchLater:
      LiveCollectionView(viewModel: watchLaterModel, dependencies: coordinator.dependencies)
    case .playlists:
      LivePlaylistsView(dependencies: coordinator.dependencies, viewModel: playlistsModel, createsPlaylist: $createsPlaylist)
    case .downloads:
      LiveDownloadsView(dependencies: coordinator.dependencies, center: downloadCenter)
    }
  }
}
