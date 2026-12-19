import SwiftUI

struct LiveWatchTabsView<UpNext: View>: View {
  let tabs: [LiveWatchTab]
  @ObservedObject var controller: LivePlayerController
  @StateObject private var comments: LiveCommentsSession
  let onChannel: (String) -> Void
  let onOpenURL: (URL) -> Void
  let upNext: UpNext
  @State private var selection = LiveWatchTab.upNext
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  init(
    tabs: [LiveWatchTab],
    videoURL: String,
    controller: LivePlayerController,
    dependencies: AppDependencies,
    onChannel: @escaping (String) -> Void,
    onOpenURL: @escaping (URL) -> Void,
    @ViewBuilder upNext: () -> UpNext
  ) {
    self.tabs = tabs
    self.controller = controller
    self.onChannel = onChannel
    self.onOpenURL = onOpenURL
    self.upNext = upNext()
    _comments = StateObject(wrappedValue: LiveCommentsSession(videoURL: videoURL, dependencies: dependencies))
  }

  var body: some View {
    if let shown = tabs.showing(selection) {
      VStack(alignment: .leading, spacing: 16) {
        if tabs.count > 1 {
          picker(shown)
        } else {
          Text(shown.title)
            .font(.title3.weight(.bold))
            .fontDesign(.rounded)
            .accessibilityAddTraits(.isHeader)
        }
        content(shown)
      }
    }
  }

  // Segments keep one size whatever the text size: a menu takes over when the text is very large.
  @ViewBuilder
  private func picker(_ shown: LiveWatchTab) -> some View {
    let choice = Picker("Section", selection: Binding(get: { shown }, set: { selection = $0 })) {
      ForEach(tabs) { Text($0.title).tag($0) }
    }
    .accessibilityIdentifier("live.video.tabs")
    if dynamicTypeSize.isAccessibilitySize {
      choice.pickerStyle(.menu).labelsHidden().fontWeight(.bold)
    } else {
      choice.pickerStyle(.segmented).controlSize(.large)
    }
  }

  @ViewBuilder
  private func content(_ tab: LiveWatchTab) -> some View {
    switch tab {
    case .upNext:
      upNext
    case .comments:
      LiveCommentsSectionView(
        session: comments,
        onChannel: onChannel,
        onSeekTimestamp: controller.seek,
        onOpenURL: onOpenURL
      )
      .equatable()
    case .chapters:
      LiveWatchChapters(controller: controller)
    }
  }
}

private struct LiveWatchChapters: View {
  @ObservedObject var controller: LivePlayerController

  var body: some View {
    let current = controller.currentDisplayedChapter?.id
    VStack(alignment: .leading, spacing: 12) {
      ForEach(controller.displayedChapters) { chapter in
        LiveChapterRow(chapter: chapter, isCurrent: chapter.id == current) {
          controller.seek(to: LivePlaybackChapterNavigator.seekTarget(for: chapter))
        }
      }
    }
    .accessibilityIdentifier("live.video.chapters")
  }
}
