import SwiftUI

extension LiveCommentRow {
  var authorLine: some View {
    HStack(spacing: 5) {
      Button {
        guard !comment.authorURL.isEmpty else { return }
        onChannel(comment.authorURL)
      } label: {
        Text(comment.author)
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(.primary)
      }
      .buttonStyle(.plain)
      .disabled(comment.authorURL.isEmpty)

      if comment.uploaderVerified {
        Image(systemName: "checkmark.seal.fill")
          .font(.caption2)
          .foregroundStyle(palette.accent)
          .accessibilityLabel("Verified")
      }

      Spacer(minLength: 4)

      if !comment.publishedDisplay.isEmpty {
        Text(comment.publishedDisplay)
          .font(.caption)
          .foregroundStyle(.secondary)
      }
    }
  }

  @ViewBuilder
  var badges: some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: 10) { badgeItems }
      VStack(alignment: .leading, spacing: 6) { badgeItems }
    }
    .font(.caption.weight(.semibold))
    .foregroundStyle(.secondary)
  }

  @ViewBuilder
  private var badgeItems: some View {
    if comment.likeCount > 0 || !comment.textualLikeCount.isEmpty {
      Label(
        comment.textualLikeCount.isEmpty
          ? String(comment.likeCount)
          : comment.textualLikeCount,
        systemImage: "hand.thumbsup"
      )
      .padding(.horizontal, 9)
      .padding(.vertical, 4)
      .background(comment.isPinned ? palette.background : palette.surface, in: Capsule())
    }
    if comment.isHeartedByUploader {
      Label("Creator heart", systemImage: "heart.fill")
        .foregroundStyle(.red)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(Color.red.opacity(0.1), in: Capsule())
    }
  }
}
