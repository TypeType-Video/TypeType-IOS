import SwiftUI

extension LiveSearchView {
  // The playlists stand between the first videos and the rest: at the end of an endless list nobody would see them.
  private static var firstVideos: Int { 5 }
  private static var firstChannels: Int { 2 }

  var searchResults: some View {
    LiveHiddenVideosReader(dependencies.hiddenVideos) { hidden in
      let sections = LiveSearchSections(viewModel.results.filter { !hidden.hides($0) })
      ScrollView {
        // A plain stack: a lazy list inside a lazy stack can lay itself out without end and freeze the page.
        VStack(alignment: .leading, spacing: LiveSpace.regular) {
          suggestion
          if !sections.channels.isEmpty { channels(sections.channels) }
          if !sections.videos.isEmpty {
            if !(sections.channels.isEmpty && sections.playlists.isEmpty) { title("Videos") }
            grid(Array(sections.videos.prefix(Self.firstVideos)))
          }
          if !sections.playlists.isEmpty { playlists(sections.playlists, isAlone: sections.videos.isEmpty) }
          grid(Array(sections.videos.dropFirst(Self.firstVideos)))
          LiveIncrementalLoadingTrigger(
            canLoadMore: viewModel.canLoadMore,
            isLoading: viewModel.isLoadingMore,
            hasFailed: viewModel.moreFailed,
            label: "Loading more search results",
            identifier: "live.search.loading-more",
            retry: { Task { await viewModel.loadMore(retrying: true) } }
          ) {
            Task { await viewModel.loadMore() }
          }
        }
        .padding(.horizontal, LiveSpace.regular)
        .padding(.top, LiveSpace.tight)
        .padding(.bottom, LiveSpace.wide)
      }
      .scrollDismissesKeyboard(.immediately)
      .accessibilityIdentifier("live.search.results")
    }
  }

  private func title(_ text: LocalizedStringKey) -> some View {
    Text(text).livePageSectionTitle().padding(.top, LiveSpace.tight)
  }

  @ViewBuilder private var suggestion: some View {
    if let suggestion = viewModel.searchSuggestion, !suggestion.isEmpty {
      LiveSearchSuggestionView(
        query: viewModel.submittedQuery, suggestion: suggestion, isCorrected: viewModel.isCorrectedSearch
      ) {
        Task { await viewModel.submit(suggestion) }
      }
    }
  }

  @ViewBuilder private func channels(_ channels: [LiveChannelResult]) -> some View {
    let shown = showsAllChannels ? channels : Array(channels.prefix(Self.firstChannels))
    HStack(alignment: .firstTextBaseline) {
      title("Channels")
      Spacer()
      if channels.count > Self.firstChannels {
        Button(showsAllChannels ? "Less" : "Show all") {
          withAnimation(LiveMotion.natural.current) { showsAllChannels.toggle() }
        }
        .liveText(.strong)
        .foregroundStyle(.secondary)
        .frame(minHeight: LiveTarget.minimum)
        .accessibilityIdentifier("live.search.channels.all")
      }
    }
    ForEach(shown, id: \.canonicalID) { channel in
      LiveSearchChannelCard(channel: channel) { dependencies.openChannel(channel.url) }
    }
  }

  private func playlists(_ playlists: [LivePlaylistResult], isAlone: Bool) -> some View {
    VStack(alignment: .leading, spacing: LiveSpace.small) {
      title("Playlists")
      if isAlone {
        LazyVGrid(
          columns: [GridItem(.adaptive(minimum: 150, maximum: 230), spacing: LiveSpace.regular, alignment: .top)],
          alignment: .leading, spacing: LiveSpace.wide
        ) { ForEach(playlists, id: \.canonicalID, content: playlist) }
      } else {
        ScrollView(.horizontal, showsIndicators: false) {
          LazyHStack(alignment: .top, spacing: LiveSpace.small) {
            ForEach(playlists, id: \.canonicalID) { playlist($0).frame(width: LiveVideoCardMetrics.smallCard) }
          }
          .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
        .scrollClipDisabled()
      }
    }
  }

  private func playlist(_ playlist: LivePlaylistResult) -> some View {
    LivePlaylistCard(
      title: playlist.title, detail: playlist.uploaderName, cover: playlist.thumbnail, count: Int(playlist.streamCount),
      identifier: "live.search.playlist"
    ) { dependencies.linkRouter.show(.playlist(playlist)) }
  }

  private func grid(_ videos: [LiveVideoItem]) -> some View {
    LazyVGrid(
      columns: [GridItem(.adaptive(minimum: 300, maximum: 520), spacing: LiveSpace.wide, alignment: .top)],
      alignment: .leading, spacing: LiveSpace.regular
    ) {
      ForEach(videos) { video in
        LiveVideoCard(
          video: video, format: .row, deArrowStore: dependencies.deArrowStore,
          onChannel: { dependencies.openChannel(video.uploaderURL) },
          action: { dependencies.playbackCoordinator.open(video) }
        )
        .liveVideoQuickActions(
          video: video, dependencies: dependencies, onOpenChannel: { dependencies.openChannel(video.uploaderURL) }
        )
      }
    }
  }
}

extension LiveHiddenVideos {
  func hides(_ result: LiveSearchResult) -> Bool {
    guard case let .video(video) = result else { return false }
    return hides(video)
  }
}
