import SwiftUI

struct LiveCollectionView: View {
  let dependencies: AppDependencies
  // StateObject: an ObservedObject created inline is replaced on every parent render after its .task ran.
  @StateObject var viewModel: LiveCollectionViewModel
  @State private var pendingRemoval: LiveLibraryVideo?
  @Environment(\.liveOpenTab) private var openTab

  init(kind: LiveLibraryCollectionKind, dependencies: AppDependencies, seed: [LiveLibraryVideo] = []) {
    self.dependencies = dependencies
    _viewModel = StateObject(
      wrappedValue: LiveCollectionViewModel(
        kind: kind,
        seed: seed,
        service: dependencies.libraryService,
        reactions: dependencies.videoReactions
      )
    )
  }

  init(viewModel: LiveCollectionViewModel, dependencies: AppDependencies) {
    self.dependencies = dependencies
    _viewModel = StateObject(wrappedValue: viewModel)
  }

  var body: some View {
    content
      .liveThemedPage()
      .liveRoutes()
      .task { await viewModel.prepare() }
      .alert("Library", isPresented: errorBinding) {
        Button("OK") { viewModel.dismissError() }
      } message: {
        Text(viewModel.errorMessage ?? "")
      }
      .accessibilityIdentifier("live.library.collection")
  }

  @ViewBuilder private var content: some View {
    switch viewModel.state {
    case .idle, .loading:
      TypeTypeSkeletonList(layout: .rows, count: 8) { Task { await viewModel.reload() } }
    case let .failed(message):
      LivePageNotice.failure("Library unavailable", message: message) { Task { await viewModel.reload() } }
    case .loaded where viewModel.videos.isEmpty:
      LivePageNotice(
        .empty, title: LocalizedStringKey(viewModel.kind.emptyTitle),
        message: Text("Videos saved here will appear in this collection."), actionTitle: "Find a video"
      ) { openTab?(.home) }
    case .loaded:
      videos
    }
  }

  private var videos: some View {
    let shown = viewModel.displayedVideos
    return ScrollView {
      LazyVGrid(
        columns: [GridItem(.adaptive(minimum: 300, maximum: 520), spacing: LiveSpace.wide, alignment: .top)],
        alignment: .leading, spacing: LiveSpace.regular
      ) {
        Section {
          ForEach(shown, content: row)
        } header: {
          LiveListSummary(count: shown.count, seconds: shown.reduce(0) { $0 + max($1.duration, 0) })
        }
      }
      .padding(.horizontal, LiveSpace.regular)
      .padding(.top, LiveSpace.tight)
      .padding(.bottom, LiveSpace.wide)
    }
    .refreshable { await viewModel.reload() }
    .background(LiveThemeBackground().ignoresSafeArea())
  }

  private func row(_ item: LiveLibraryVideo) -> some View {
    LiveVideoCard(
      video: item.video, format: .row, deArrowStore: dependencies.deArrowStore,
      onChannel: { dependencies.openChannel(item.channelURL) },
      action: { dependencies.playbackCoordinator.open(item.video) }
    )
    .liveVideoQuickActions(
      video: item.video,
      dependencies: dependencies,
      onOpenChannel: { dependencies.openChannel(item.channelURL) },
      removal: LiveVideoRemoval(title: "Remove from collection") { pendingRemoval = item }
    )
    .liveConfirmPopover(
      isPresented: Binding(get: { pendingRemoval?.id == item.id }, set: { if !$0 { pendingRemoval = nil } }),
      title: String(localized: "Remove from \(viewModel.kind.title)?"),
      confirmTitle: "Remove"
    ) {
      Task { await viewModel.remove(item) }
      pendingRemoval = nil
    }
    .accessibilityIdentifier("live.library.video")
  }

  private var errorBinding: Binding<Bool> {
    Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.dismissError() } })
  }
}

// How much there is to watch: the number of videos and their time put together.
struct LiveListSummary: View {
  let count: Int
  let seconds: Int64

  var body: some View {
    text
      .liveText(.detail)
      .foregroundStyle(.secondary)
      .frame(maxWidth: .infinity, alignment: .leading)
  }

  private var text: Text {
    let videos = Text("\(count) videos")
    guard seconds >= 60 else { return videos }
    let time = Duration.seconds(seconds).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    return videos + Text(verbatim: " · \(time)")
  }
}
