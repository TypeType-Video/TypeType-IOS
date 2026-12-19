import SwiftUI

struct LiveReactionPill: View {
  let reaction: LiveVideoReaction?
  let offersDislike: Bool
  let likeCount: Int64
  let onToggle: (LiveVideoReaction) -> Void
  @Environment(\.themePalette) private var palette

  var body: some View {
    HStack(spacing: 0) {
      half(.like) {
        HStack(spacing: 6) {
          icon("hand.thumbsup", of: .like)
          likeText
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
        }
        .padding(.leading, 14)
        .padding(.trailing, offersDislike ? 12 : 14)
      }
      .accessibilityLabel(reaction == .like ? "Liked" : "Like")
      .accessibilityValue(Text(verbatim: Self.countText(likeCount) ?? ""))
      .accessibilityIdentifier("live.video.like")

      if offersDislike {
        Rectangle()
          .fill(Color.primary.opacity(0.22))
          .frame(width: 1, height: 20)
          .accessibilityHidden(true)
        half(.dislike) {
          icon("hand.thumbsdown", of: .dislike)
            .padding(.leading, 12)
            .padding(.trailing, 14)
        }
        .accessibilityLabel(reaction == .dislike ? "Disliked" : "Dislike")
        .accessibilityIdentifier("live.video.dislike")
      }
    }
    .background { LiveActionCapsuleBackground().padding(.vertical, 2) }
  }

  // The service's own count. A like stays on the instance, so it never changes this number.
  static func countText(_ count: Int64) -> String? {
    count > 0 ? LiveVideoMetadataFormatter.compactCount(count) : nil
  }

  private var likeText: Text {
    Self.countText(likeCount).map { Text(verbatim: $0) } ?? Text("Like")
  }

  private func icon(_ name: String, of side: LiveVideoReaction) -> some View {
    Image(systemName: reaction == side ? "\(name).fill" : name)
      .font(.body.weight(.medium))
  }

  private func half<Label: View>(
    _ side: LiveVideoReaction,
    @ViewBuilder label: () -> Label
  ) -> some View {
    let isOn = reaction == side
    return Button { onToggle(side) } label: {
      label()
        .foregroundStyle(isOn ? palette.activeActionForeground : .primary)
        .frame(minWidth: 44, minHeight: 44)
        .background { if isOn { fill(side) } }
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(isOn ? .isSelected : [])
  }

  // A capsule running past the divider and cut there: round outside, straight inside, at any text size.
  private func fill(_ side: LiveVideoReaction) -> some View {
    Capsule()
      .fill(palette.activeActionFill)
      .padding(side == .like ? .trailing : .leading, offersDislike ? -80 : 0)
      .padding(.vertical, 2)
      .clipShape(Rectangle())
  }
}
