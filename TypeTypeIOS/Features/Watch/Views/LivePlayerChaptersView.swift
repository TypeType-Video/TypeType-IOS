import SwiftUI

struct LivePlayerChaptersView: View {
  @ObservedObject var controller: LivePlayerController
  var onSelect: () -> Void

  var body: some View {
    NavigationStack {
      ScrollViewReader { proxy in
        List {
          LiveSection {
            ForEach(controller.displayedChapters) { chapter in
              LiveChapterRow(chapter: chapter, isCurrent: chapter.id == controller.currentDisplayedChapter?.id) {
                controller.seek(to: LivePlaybackChapterNavigator.seekTarget(for: chapter))
                onSelect()
              }
              .id(chapter.id)
            }
          }
        }
        .liveGroupedList()
        .contentMargins(.top, 4, for: .scrollContent)
        .onAppear {
          if let current = controller.currentDisplayedChapter { proxy.scrollTo(current.id, anchor: .center) }
        }
      }
      .navigationTitle("Chapters")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .confirmationAction) {
          Button("Done", action: onSelect)
        }
      }
    }
    .accessibilityIdentifier("live.player.chapters")
  }
}
