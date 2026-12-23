import SwiftUI

struct LiveCommentRow: View {
  @Environment(\.themePalette) var palette
  let comment: LiveCommentItem
  @ObservedObject var threads: LiveCommentThreads
  let voice: LiveCommentVoicePlayer
  let translations: LiveCommentTranslations
  let animatesGIFs: Bool
  let onChannel: (String) -> Void
  let onSeekTimestamp: (Double) -> Void
  let onOpenURL: (URL) -> Void

  private var thread: LiveCommentThreads.Thread {
    threads.thread(for: comment)
  }

  var body: some View {
    HStack(alignment: .top, spacing: LiveSpace.small) {
      LiveRemoteImage(url: comment.authorAvatar)
        .frame(width: 38, height: 38)
        .clipShape(Circle())

      VStack(alignment: .leading, spacing: LiveSpace.tight) {
        if comment.isPinned {
          Label("Pinned", systemImage: "pin.fill")
            .liveText(.detail)
            .foregroundStyle(.secondary)
        }
        authorLine

        LiveCommentText(
          comment: comment,
          font: .body,
          translations: translations,
          onSeekTimestamp: onSeekTimestamp,
          onOpenURL: onOpenURL
        )

        LiveCommentAttachments(comment: comment, voice: voice, animatesGIFs: animatesGIFs)

        badges

        if comment.replyCount > 0 {
          repliesControl
        }

        if thread.isVisible {
          repliesList
        }

        if let errorMessage = thread.errorMessage {
          Text(errorMessage)
            .liveText(.detail)
            .foregroundStyle(.red)
        }
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private var repliesControl: some View {
    Button {
      Task { await threads.toggle(comment) }
    } label: {
      HStack(spacing: LiveSpace.tight) {
        if thread.isLoading {
          ProgressView()
            .controlSize(.small)
        }
        if thread.isVisible {
          Text("Hide replies")
        } else if comment.replyCount == 1 {
          Text("\(comment.replyCount) reply")
        } else {
          Text("\(comment.replyCount) replies")
        }
      }
      .liveText(.strong)
    }
    .disabled(thread.isLoading || comment.repliesPage?.isEmpty != false)
  }

  private var repliesList: some View {
    VStack(alignment: .leading, spacing: LiveSpace.small) {
      ForEach(thread.replies) { reply in
        LiveCommentReplyRow(
          comment: reply,
          voice: voice,
          translations: translations,
          animatesGIFs: animatesGIFs,
          onChannel: onChannel,
          onSeekTimestamp: onSeekTimestamp,
          onOpenURL: onOpenURL
        )
      }
      if thread.nextPage?.isEmpty == false {
        Button("Load more replies") {
          Task { await threads.loadMore(comment) }
        }
        .disabled(thread.isLoading)
      }
    }
    .padding(.leading, LiveSpace.hair)
    .padding(.top, 3)
  }
}
