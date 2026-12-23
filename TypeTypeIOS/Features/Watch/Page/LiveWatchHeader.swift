import SwiftUI

struct LiveWatchHeader: View {
  let video: LiveVideoItem
  let title: String
  let hasDescription: Bool
  let onDescription: () -> Void
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  var body: some View {
    Button(action: onDescription) {
      VStack(alignment: .leading, spacing: LiveSpace.hair) {
        if title.isEmpty {
          VStack(alignment: .leading, spacing: LiveSpace.tight) {
            TypeTypeSkeleton(cornerRadius: 6).frame(height: 22)
            TypeTypeSkeleton(cornerRadius: 6).frame(width: 180, height: 22)
            TypeTypeSkeleton(cornerRadius: 5).frame(width: 130, height: 14)
          }
        } else {
          Text(title)
            .liveText(.section)
            .foregroundStyle(.primary)
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
            .minimumScaleFactor(0.85)
            .multilineTextAlignment(.leading)
          if hasDescription || LiveWatchStatistics.saysSomething(of: video) {
            LiveWatchStatistics(video: video, showsMore: hasDescription)
          }
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .allowsHitTesting(!title.isEmpty && hasDescription)
    .accessibilityHint(hasDescription ? Text("Shows the description") : Text(verbatim: ""))
    .accessibilityIdentifier("live.video.description.toggle")
  }
}

struct LiveWatchStatistics: View {
  let video: LiveVideoItem
  var showsMore = false

  var body: some View {
    HStack(alignment: .firstTextBaseline, spacing: LiveSpace.tight) {
      if video.isLive {
        Text("LIVE")
          .liveText(.detail).fontWeight(.semibold)
          .foregroundStyle(.white)
          .padding(.horizontal, LiveSpace.tight)
          .padding(.vertical, 2)
          .background(Color.red, in: RoundedRectangle(cornerRadius: LiveSpace.hair, style: .continuous))
          .accessibilityLabel("Live")
      }
      summary
        .liveText(.detail)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.leading)
    }
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier("live.video.statistics")
  }

  static func saysSomething(of video: LiveVideoItem) -> Bool { video.isLive || !details(of: video).isEmpty }

  private static func details(of video: LiveVideoItem) -> String {
    [LiveVideoMetadataFormatter.audience(video), LiveVideoMetadataFormatter.publication(video)]
      .filter { !$0.isEmpty }
      .joined(separator: " · ")
  }

  // One text, so that it wraps between words when it is large.
  private var summary: Text {
    let details = Self.details(of: video)
    guard showsMore else { return Text(verbatim: details) }
    let more = Text("more").fontWeight(.semibold).foregroundStyle(Color.primary)
    return details.isEmpty ? more : Text(verbatim: details + "\u{00A0}· ") + more
  }
}

struct LiveWatchDescription: View {
  let video: LiveVideoItem
  let title: String
  let text: String?
  let dislikeCount: Int64
  let onSeekTimestamp: (TimeInterval) -> Void
  let onOpenURL: (URL) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: LiveSpace.regular) {
      VStack(alignment: .leading, spacing: LiveSpace.hair) {
        Text(title).liveText(.title).foregroundStyle(Color.primary)
        LiveWatchStatistics(video: video)
        let published = LiveVideoMetadataFormatter.fullPublication(video)
        if !published.isEmpty { Text("Published \(published)") }
        if dislikeCount > 0 { Text("Dislikes: \(LiveVideoMetadataFormatter.compactCount(dislikeCount))") }
      }
      .liveText(.detail)
      .foregroundStyle(.secondary)
      if let text, !text.isEmpty {
        InteractiveText(
          text: text, font: .body, lineLimit: nil, onSeekTimestamp: onSeekTimestamp, onOpenURL: onOpenURL
        )
        .lineSpacing(LiveSpace.hair)
        .textSelection(.enabled)
      } else {
        Text("This video has no description.").foregroundStyle(.secondary)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}
