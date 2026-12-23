import SwiftUI

struct LiveReactionButtons: View {
  let reaction: LiveVideoReaction?
  let offersDislike: Bool
  let likeCount: Int64
  let onToggle: (LiveVideoReaction) -> Void

  var body: some View {
    HStack(spacing: LiveSpace.tight) {
      Button { onToggle(.like) } label: {
        LiveBareActionLabel(icon: icon("hand.thumbsup", of: .like), text: Self.countText(likeCount), isActive: reaction == .like, alignment: .leading)
      }
      .accessibilityLabel(reaction == .like ? "Liked" : "Like")
      .accessibilityValue(Text(verbatim: Self.countText(likeCount) ?? ""))
      .accessibilityAddTraits(reaction == .like ? .isSelected : [])
      .accessibilityIdentifier("live.video.like")
      if offersDislike {
        Button { onToggle(.dislike) } label: {
          LiveBareActionLabel(icon: icon("hand.thumbsdown", of: .dislike), isActive: reaction == .dislike)
        }
        .accessibilityLabel(reaction == .dislike ? "Disliked" : "Dislike")
        .accessibilityAddTraits(reaction == .dislike ? .isSelected : [])
        .accessibilityIdentifier("live.video.dislike")
      }
    }
    .buttonStyle(LivePressStyle())
    .liveMotion(.quick, value: reaction)
  }

  // The service's own count. A like stays on the instance, so it never changes this number.
  static func countText(_ count: Int64) -> String? {
    count > 0 ? LiveVideoMetadataFormatter.compactCount(count) : nil
  }

  private func icon(_ name: String, of side: LiveVideoReaction) -> String {
    reaction == side ? "\(name).fill" : name
  }
}

// A sign alone, without a shape around it: easy to reach, quiet to the eye.
struct LiveBareActionLabel: View {
  let icon: String
  var text: String?
  var isActive = false
  var alignment: Alignment = .center
  @Environment(\.themePalette) private var palette

  var body: some View {
    HStack(spacing: LiveSpace.tight) {
      Image(systemName: icon).font(.system(size: 20, weight: .medium)).contentTransition(.symbolEffect(.replace))
      if let text { Text(verbatim: text).liveText(.strong).monospacedDigit().lineLimit(1) }
    }
    .foregroundStyle(isActive ? palette.accent : .primary)
    .frame(minWidth: LiveTarget.minimum, minHeight: LiveTarget.minimum, alignment: alignment)
    .contentShape(Rectangle())
  }
}
