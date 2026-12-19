import SwiftUI

struct LiveCompactVideoRow: View {
  let video: LiveVideoItem
  let details: [String]
  let progress: Double?
  @ObservedObject var deArrowStore: LiveDeArrowStore
  let action: () -> Void
  @Environment(\.liveQuickActionsMenu) private var quickActionsMenu
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @State private var showsActions = false

  // Beside a thumbnail, very large text has room for a few letters only.
  private var isStacked: Bool { dynamicTypeSize.isAccessibilitySize }

  var body: some View {
    content
      .accessibilityElement(children: .combine)
      .liveQuickActionsPress(showsActions: $showsActions, action: action)
      .overlay(alignment: isStacked ? .bottomTrailing : .topTrailing) {
        if let quickActionsMenu {
          LiveDotMenu(isPresented: $showsActions) {
            quickActionsMenu
          }
          .accessibilityLabel("More actions for \(branding.title)")
        }
      }
      .task { await deArrowStore.prepare(video) }
  }

  private var content: some View {
    let layout = isStacked
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
      : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
    return layout {
      thumbnail
      VStack(alignment: .leading, spacing: 5) {
        Text(branding.title)
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(.primary)
          .lineLimit(isStacked ? 4 : 2)
          .multilineTextAlignment(.leading)
        ForEach(details.filter { !$0.isEmpty }, id: \.self) { detail in
          Text(verbatim: detail)
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.trailing, quickActionsMenu == nil ? 0 : 28)
    }
  }

  private var thumbnail: some View {
    Color.clear
      .aspectRatio(16 / 9, contentMode: .fit)
      .frame(width: isStacked ? nil : 148)
      .overlay { LiveRemoteImage(url: branding.thumbnailURL) }
      .clipped()
      .overlay(alignment: .bottomTrailing) {
        if !video.isLive, video.duration > 0 {
          Text(LiveVideoMetadataFormatter.duration(video.duration))
            .font(.caption2.monospacedDigit().weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(.black.opacity(0.84))
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .padding(5)
        }
      }
      .liveThumbnailProgress(progress)
      .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
  }

  private var branding: LiveVideoBranding {
    deArrowStore.branding(for: video)
  }
}
