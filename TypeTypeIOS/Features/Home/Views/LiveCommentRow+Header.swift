import SwiftUI

extension LiveCommentRow {
  var authorLine: some View {
    HStack(spacing: LiveSpace.hair) {
      Button {
        guard !comment.authorURL.isEmpty else { return }
        onChannel(comment.authorURL)
      } label: {
        Text(comment.author)
          .liveText(.strong)
          .foregroundStyle(.primary)
      }
      .buttonStyle(.plain)
      .disabled(comment.authorURL.isEmpty)

      if comment.uploaderVerified {
        Image(systemName: "checkmark.seal.fill")
          .liveText(.detail)
          .foregroundStyle(palette.accent)
          .accessibilityLabel("Verified")
      }

      Spacer(minLength: 4)

      if !comment.publishedDisplay.isEmpty {
        Text(comment.publishedDisplay)
          .liveText(.detail)
          .foregroundStyle(.secondary)
      }
    }
  }

  @ViewBuilder
  var badges: some View {
    if hasLikes || comment.isHeartedByUploader {
      HStack(spacing: LiveSpace.small) {
        if hasLikes {
          Label {
            Text(verbatim: likes)
          } icon: {
            Image(systemName: "hand.thumbsup")
          }
          .labelStyle(LiveTightLabelStyle())
          .accessibilityLabel(Text("\(likes) likes"))
        }
        if comment.isHeartedByUploader {
          Image(systemName: "heart.fill")
            .foregroundStyle(palette.accent)
            .accessibilityLabel("Creator heart")
        }
      }
      .liveText(.detail)
      .foregroundStyle(.secondary)
    }
  }

  private var hasLikes: Bool { comment.likeCount > 0 || !comment.textualLikeCount.isEmpty }

  private var likes: String {
    comment.textualLikeCount.isEmpty
      ? LiveVideoMetadataFormatter.compactCount(Int64(comment.likeCount))
      : comment.textualLikeCount
  }
}

private struct LiveTightLabelStyle: LabelStyle {
  func makeBody(configuration: Configuration) -> some View {
    HStack(spacing: LiveSpace.hair) {
      configuration.icon
      configuration.title
    }
  }
}
