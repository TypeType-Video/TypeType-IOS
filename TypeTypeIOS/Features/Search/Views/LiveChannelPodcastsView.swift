import SwiftUI

struct LiveChannelPodcastsView: View {
  let podcasts: [LivePodcastItem]
  let isLoading: Bool
  let canLoadMore: Bool
  let hasFailed: Bool
  let onSelect: (LivePodcastItem) -> Void
  let onLoadMore: (_ retrying: Bool) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: LiveSpace.small) {
      Text("Podcasts")
        .liveText(.section)
        .accessibilityAddTraits(.isHeader)
      ScrollView(.horizontal) {
        LazyHStack(alignment: .top, spacing: LiveSpace.small) {
          ForEach(podcasts) { podcast in
            tile(podcast)
              .onAppear { if canLoadMore, !isLoading, podcast.id == podcasts.last?.id { onLoadMore(false) } }
          }
          if isLoading { ProgressView().frame(width: LiveTarget.minimum, height: 150) }
          if hasFailed { LiveRetryMoreButton { onLoadMore(true) }.frame(height: 150) }
        }
        .padding(.horizontal, LiveSpace.regular)
      }
      .scrollIndicators(.hidden)
      .padding(.horizontal, -LiveSpace.regular)
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("live.channel.podcasts")
  }

  private func tile(_ podcast: LivePodcastItem) -> some View {
    Button { onSelect(podcast) } label: {
      VStack(alignment: .leading, spacing: LiveSpace.tight) {
        LiveRemoteImage(url: URL(string: podcast.thumbnailURL))
          .frame(width: 150, height: 150)
          .clipShape(RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous))
        Text(verbatim: podcast.title)
          .liveText(.strong)
          .multilineTextAlignment(.leading)
          .lineLimit(2)
          .frame(width: 150, alignment: .leading)
      }
    }
    .buttonStyle(.plain)
  }
}
