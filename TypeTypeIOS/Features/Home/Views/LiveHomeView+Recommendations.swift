import SwiftUI

extension LiveHomeView {
  @ViewBuilder
  var recommendationsSection: some View {
    if viewModel.isPreparing {
      preparation
    } else if !viewModel.videos.isEmpty {
      Text(viewModel.showsTrending ? "Trending" : "Recommended")
        .livePageSectionTitle()
        .padding(.top, LiveSpace.tight)
        .padding(.bottom, -LiveSpace.tight)
    }

    LiveHiddenVideosReader(coordinator.dependencies.hiddenVideos) { hidden in
      let resumed = unfinished(hidden).first?.video.canonicalID
      // Already large at the top of the page.
      let videos = hidden.visible(viewModel.videos).filter { $0.canonicalID != resumed }
      if viewModel.offersCategories, layout == .categories {
        shortsShelf
        LiveRecommendationShelves(shelves: viewModel.shelves(of: videos)) { recommendation($0, format: .large) }
      } else if horizontalSizeClass == .regular {
        grid(videos)
      } else {
        LiveAlternatingFeed(videos: videos, order: viewModel.videos, interlude: { shortsShelf }) {
          recommendation($0, format: $1)
        }
      }
    }
    .liveMotion(.natural, value: refusals.states)

    LiveIncrementalLoadingTrigger(
      canLoadMore: viewModel.canLoadMore,
      isLoading: viewModel.isLoadingMore,
      hasFailed: viewModel.moreFailed,
      label: "Loading more recommendations",
      identifier: "live.home.loading-more",
      retry: { Task { await viewModel.loadMore(retrying: true) } }
    ) {
      Task { await viewModel.loadMore() }
    }

    if viewModel.offersNotInterested, pageFeedback.isAvailable, !viewModel.canLoadMore, !viewModel.videos.isEmpty {
      LivePageFeedbackRow(model: pageFeedback)
    }
  }

  private func grid(_ videos: [LiveVideoItem]) -> some View {
    VStack(alignment: .leading, spacing: LiveSpace.wide) {
      cards(videos.prefix(Self.gridLead))
      shortsShelf
      cards(videos.dropFirst(Self.gridLead))
    }
  }

  // Fills whole rows of two, three and four cards.
  private static var gridLead: Int { 12 }

  private func cards(_ videos: ArraySlice<LiveVideoItem>) -> some View {
    LazyVGrid(
      columns: [GridItem(.adaptive(minimum: 300, maximum: 520), spacing: LiveSpace.wide, alignment: .top)],
      alignment: .leading,
      spacing: LiveSpace.wide
    ) {
      ForEach(videos) { recommendation($0, format: .large) }
    }
  }

  @ViewBuilder
  private func recommendation(_ video: LiveVideoItem, format: LiveVideoCard.Format) -> some View {
    if let refusal = refusals.state(for: video) {
      refused(video, state: refusal)
        .transition(.opacity)
    } else {
      card(video, format: format)
        .transition(.opacity)
    }
  }

  private func refused(_ video: LiveVideoItem, state: LiveRecommendationRefusals.State) -> some View {
    LiveRefusedRecommendationCard(
      state: state,
      videoTitle: coordinator.dependencies.deArrowStore.branding(for: video).title,
      onExplain: { reason in Task { report(await refusals.explain(video, reason: reason)) } },
      onUndo: { Task { report(await refusals.undo(video)) } }
    )
  }

  private var preparation: some View {
    HStack(spacing: LiveSpace.regular) {
      LiveLittleTelevision(state: .zapping, size: 56)
      Text("Your home page is being prepared. It will show up by itself.")
        .liveText(.text)
        .foregroundStyle(.secondary)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier("live.home.preparing")
  }

  private func card(_ video: LiveVideoItem, format: LiveVideoCard.Format) -> some View {
    LiveVideoCard(
      video: video,
      format: format,
      deArrowStore: coordinator.dependencies.deArrowStore,
      onChannel: { openChannel(video.uploaderURL) },
      action: { open(video) }
    )
    .liveVideoQuickActions(
      video: video,
      dependencies: coordinator.dependencies,
      onOpenChannel: { openChannel(video.uploaderURL) },
      onNotInterested: viewModel.offersNotInterested && refusals.isAvailable
        ? { Task { report(await refusals.refuse(video)) } }
        : nil
    )
  }

  private func report(_ failure: String?) {
    if let failure { toasts?.show(failure, tone: .failure) }
  }
}
