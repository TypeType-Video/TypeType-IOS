import SwiftUI

struct LivePlaybackQueueSheet: View {
  @ObservedObject var coordinator: LivePlaybackCoordinator
  let deArrowStore: LiveDeArrowStore
  @Environment(\.dismiss) private var dismiss
  @State private var upcomingOverride: Bool?

  var body: some View {
    NavigationStack {
      List {
        Section {
          ForEach(
            Array(coordinator.queue.videos.enumerated().prefix(shownCount)),
            id: \.element.url
          ) { index, video in
            LivePlaybackQueueRow(
              video: video,
              isCurrent: index == coordinator.queue.currentIndex,
              deArrowStore: deArrowStore,
              onPlay: {
                coordinator.play(index: index)
                dismiss()
              },
              onPlayNext: {
                coordinator.playNext(index: index)
              },
              onRemove: {
                coordinator.remove(index: index)
              }
            )
          }
        } header: {
          header.liveThemedListHeader()
        }
      }
      .liveThemedList()
      .navigationTitle("Playback queue")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar { toolbar }
    }
    .presentationDetents([.medium, .large])
    .presentationDragIndicator(.visible)
    .accessibilityIdentifier("live.playback.queue.sheet")
  }

  private var header: some View {
    VStack(alignment: .leading, spacing: LiveSpace.hair) {
      Text(
        coordinator.queue.title.isEmpty
          ? String(localized: "Playback queue")
          : coordinator.queue.title
      )
      .liveText(.title)
      HStack {
        Text("\(coordinator.queue.videos.count) videos")
          .liveText(.detail)
        Spacer()
        if hasUpcoming {
          Button(upcomingHidden ? LocalizedStringKey("Show upcoming") : "Hide upcoming", systemImage: upcomingHidden ? "eye" : "eye.slash") {
            upcomingOverride = !upcomingHidden
          }
          .liveText(.detail)
          .accessibilityIdentifier("live.playback.queue.upcoming")
        }
      }
    }
    .textCase(nil)
  }

  private var hasUpcoming: Bool {
    coordinator.queue.currentIndex + 1 < coordinator.queue.videos.count
  }

  private var upcomingHidden: Bool {
    upcomingOverride ?? coordinator.controller?.settings.hidesUpcomingPlaylistVideos ?? false
  }

  private var shownCount: Int {
    upcomingHidden ? coordinator.queue.currentIndex + 1 : coordinator.queue.videos.count
  }

  @ToolbarContentBuilder
  private var toolbar: some ToolbarContent {
    ToolbarItem(placement: .topBarLeading) {
      Menu {
        Button("Shuffle upcoming", systemImage: "shuffle", action: coordinator.shuffleUpcoming)
          .disabled(coordinator.queue.videos.count - coordinator.queue.currentIndex <= 2)
        Button(
          LocalizedStringKey(coordinator.queue.repeatMode.title),
          systemImage: coordinator.queue.repeatMode.symbol,
          action: coordinator.cycleRepeatMode
        )
        Button("Clear queue", systemImage: "trash", role: .destructive) {
          coordinator.clearQueueKeepingPlayback()
          dismiss()
        }
      } label: {
        Image(systemName: "ellipsis")
      }
      .accessibilityLabel("Queue options")
    }
    ToolbarItem(placement: .topBarTrailing) {
      Button("Done") { dismiss() }
    }
  }
}
