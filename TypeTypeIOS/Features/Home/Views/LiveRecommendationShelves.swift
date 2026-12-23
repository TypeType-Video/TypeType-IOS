import SwiftUI

struct LiveRecommendationShelves<Card: View>: View {
  let shelves: [LiveRecommendationShelf]
  @ViewBuilder let content: (LiveVideoItem) -> Card

  var body: some View {
    LazyVStack(alignment: .leading, spacing: LiveSpace.section) {
      ForEach(shelves) { shelf in
        VStack(alignment: .leading, spacing: LiveSpace.small) {
          VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: shelf.title)
              .liveText(.title)
            Text(verbatim: LiveAlgorithmLabels.row(shelf.reason))
              .liveText(.text)
              .foregroundStyle(.secondary)
          }
          .accessibilityElement(children: .combine)
          .accessibilityAddTraits(.isHeader)
          row(shelf.videos)
        }
        .accessibilityIdentifier("live.home.shelf.\(shelf.id)")
      }
    }
  }

  private func row(_ videos: [LiveVideoItem]) -> some View {
    ScrollView(.horizontal) {
      LazyHStack(alignment: .top, spacing: LiveSpace.small) {
        ForEach(videos) { video in
          content(video).frame(width: 290)
        }
      }
      .scrollTargetLayout()
    }
    .scrollTargetBehavior(.viewAligned)
    .scrollIndicators(.hidden)
    .scrollClipDisabled()
  }
}
