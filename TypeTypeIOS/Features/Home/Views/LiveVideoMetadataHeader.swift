import SwiftUI

struct LiveVideoMetadataHeader: View {
  let video: LiveVideoItem
  let title: String
  let description: String?
  let dislikeCount: Int64
  let onSeekTimestamp: (TimeInterval) -> Void
  let onOpenURL: (URL) -> Void
  @State private var isExpanded = false
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      Button {
        withAnimation(.snappy(duration: 0.22)) { isExpanded.toggle() }
      } label: {
        VStack(alignment: .leading, spacing: 6) {
          if title.isEmpty {
            TypeTypeSkeleton(cornerRadius: 6).frame(maxWidth: 260).frame(height: 24)
          } else {
            Text(title)
              .font(.title2.weight(.bold))
              .fontDesign(.rounded)
              .foregroundStyle(.primary)
              .lineLimit(isExpanded || dynamicTypeSize.isAccessibilitySize ? nil : 2)
              .multilineTextAlignment(.leading)
          }
          subtitle
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityHint(isExpanded ? "Hides the description" : "Shows the description")
      .accessibilityIdentifier("live.video.description.toggle")

      if isExpanded {
        expandedDetails
          .frame(maxWidth: .infinity, alignment: .leading)
          .padding(.top, 14)
          .transition(.opacity)
      }
    }
  }

  private var subtitle: some View {
    HStack(alignment: .firstTextBaseline, spacing: 8) {
      if video.isLive {
        Text("LIVE")
          .font(.caption2.weight(.bold))
          .foregroundStyle(.white)
          .padding(.horizontal, 6)
          .padding(.vertical, 2)
          .background(Color.red, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
          .accessibilityLabel("Live")
      }
      summary
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.leading)
    }
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier("live.video.statistics")
  }

  // One text, so that it wraps between words when it is large.
  private var summary: Text {
    let details = [LiveVideoMetadataFormatter.audience(video), LiveVideoMetadataFormatter.publication(video)]
      .filter { !$0.isEmpty }
    let toggle = Text(isExpanded ? "less" : "more").fontWeight(.semibold).foregroundStyle(Color.primary)
    return details.isEmpty ? toggle : Text(verbatim: details.joined(separator: " · ") + "\u{00A0}· ") + toggle
  }

  private var expandedDetails: some View {
    VStack(alignment: .leading, spacing: 12) {
      if let description, !description.isEmpty {
        InteractiveText(
          text: description,
          font: .body,
          lineLimit: nil,
          onSeekTimestamp: onSeekTimestamp,
          onOpenURL: onOpenURL
        )
        .lineSpacing(4)
        .textSelection(.enabled)
      }
      let published = LiveVideoMetadataFormatter.fullPublication(video)
      if !published.isEmpty {
        Text("Published \(published)")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
      if dislikeCount > 0 {
        Text("Dislikes: \(LiveVideoMetadataFormatter.compactCount(dislikeCount))")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
  }
}
