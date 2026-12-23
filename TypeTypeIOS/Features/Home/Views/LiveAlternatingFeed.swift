import SwiftUI

// One large card, then two rows: the eye rests without the feed becoming a wall of pictures.
enum LiveFeedRhythm {
  static let group = 3

  static func format(at place: Int) -> LiveVideoCard.Format {
    place.isMultiple(of: group) ? .large : .row
  }
}

struct LiveAlternatingFeed<Card: View, Interlude: View>: View {
  let videos: [LiveVideoItem]
  // A hidden video leaves its place empty: the cards that stay keep their size.
  let order: [LiveVideoItem]
  @ViewBuilder let interlude: () -> Interlude
  let card: (LiveVideoItem, LiveVideoCard.Format) -> Card

  init(
    videos: [LiveVideoItem],
    order: [LiveVideoItem],
    @ViewBuilder interlude: @escaping () -> Interlude = { EmptyView() },
    @ViewBuilder card: @escaping (LiveVideoItem, LiveVideoCard.Format) -> Card
  ) {
    self.videos = videos
    self.order = order
    self.interlude = interlude
    self.card = card
  }

  var body: some View {
    let places = Dictionary(order.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { first, _ in first })
    let last = videos.lastIndex { (places[$0.id] ?? 0) < LiveFeedRhythm.group } ?? -1
    LazyVStack(alignment: .leading, spacing: LiveSpace.wide) {
      ForEach(videos.prefix(last + 1)) { card($0, LiveFeedRhythm.format(at: places[$0.id] ?? 0)) }
      interlude()
      ForEach(videos.dropFirst(last + 1)) { card($0, LiveFeedRhythm.format(at: places[$0.id] ?? 0)) }
    }
  }
}
