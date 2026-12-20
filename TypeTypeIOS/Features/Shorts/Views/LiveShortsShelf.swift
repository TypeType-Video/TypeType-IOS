import SwiftUI

struct LiveShortsShelf: View {
  let shorts: [LiveVideoItem]
  @ObservedObject var deArrowStore: LiveDeArrowStore
  let onSelect: (LiveVideoItem) -> Void
  @ScaledMetric(relativeTo: .subheadline) private var width: CGFloat = 138

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text("Shorts").livePageSectionTitle()
      ScrollView(.horizontal) {
        LazyHStack(alignment: .top, spacing: 12) {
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
    VStack(alignment: .leading, spacing: 6) {
      LiveRemoteImage(url: short.thumbnail)
        .frame(width: min(width, 220), height: min(width, 220) * 16 / 9)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        // The picture is wider than its card: without this it takes the taps of its neighbours.
        .allowsHitTesting(false)
      Text(verbatim: deArrowStore.branding(for: short).title)
        .font(.subheadline.weight(.medium))
        .lineLimit(2)
        .multilineTextAlignment(.leading)
    }
    .frame(width: min(width, 220), alignment: .leading)
    .contentShape(Rectangle())
  }
}
