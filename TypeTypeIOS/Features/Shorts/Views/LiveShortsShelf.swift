import SwiftUI

struct LiveShortsShelf: View {
  let shorts: [LiveVideoItem]
  @ObservedObject var deArrowStore: LiveDeArrowStore
  let onSelect: (LiveVideoItem) -> Void
  @ScaledMetric(relativeTo: .subheadline) private var width: CGFloat = 138

  var body: some View {
    VStack(alignment: .leading, spacing: LiveSpace.small) {
      Text("Shorts").livePageSectionTitle()
      ScrollView(.horizontal) {
        LazyHStack(alignment: .top, spacing: LiveSpace.small) {
          ForEach(shorts) { short in
            Button { onSelect(short) } label: { card(short) }
              .buttonStyle(.plain)
              .accessibilityLabel(Text(verbatim: "\(deArrowStore.branding(for: short).title), \(short.uploaderName)"))
              .accessibilityHint("Opens the Shorts player.")
              .accessibilityIdentifier("live.home.short")
          }
        }
        .scrollTargetLayout()
      }
      .scrollTargetBehavior(.viewAligned)
      .scrollIndicators(.hidden)
      .scrollClipDisabled()
    }
    .accessibilityIdentifier("live.home.shorts")
  }

  private func card(_ short: LiveVideoItem) -> some View {
    VStack(alignment: .leading, spacing: LiveSpace.tight) {
      LiveRemoteImage(url: short.thumbnail)
        .frame(width: min(width, 220), height: min(width, 220) * 16 / 9)
        .clipShape(RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous))
        // The picture is wider than its card: without this it takes the taps of its neighbours.
        .allowsHitTesting(false)
      Text(verbatim: deArrowStore.branding(for: short).title)
        .liveText(.strong)
        .lineLimit(2)
        .multilineTextAlignment(.leading)
    }
    .frame(width: min(width, 220), alignment: .leading)
    .contentShape(Rectangle())
  }
}
