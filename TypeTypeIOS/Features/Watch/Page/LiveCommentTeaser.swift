import SwiftUI

// The first comment is the door to all of them.
struct LiveCommentTeaser: View {
  let session: LiveCommentsSession
  // On a short screen one line is enough: the next video must stay in sight.
  let isShort: Bool
  let onOpen: () -> Void
  @ObservedObject private var comments: LiveCommentsViewModel
  @Environment(\.liveWatchExtrasEnabled) private var extrasEnabled
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  init(session: LiveCommentsSession, isShort: Bool, onOpen: @escaping () -> Void) {
    self.session = session
    self.isShort = isShort
    self.onOpen = onOpen
    comments = session.comments
  }

  var body: some View {
    Group {
      if comments.state == .disabled {
        Text("Comments are disabled for this video.")
          .liveText(.detail)
          .foregroundStyle(.secondary)
          .padding(.vertical, LiveSpace.hair)
      } else if let line {
        Button(action: onOpen) {
          HStack(spacing: LiveSpace.small) {
            if !dynamicTypeSize.isAccessibilitySize {
              Image(systemName: "quote.opening")
                .font(.title3.weight(.bold))
                .foregroundStyle(.tertiary)
                .frame(maxHeight: .infinity, alignment: isShort ? .center : .top)
                .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
              if !isShort {
                HStack(spacing: LiveSpace.hair) {
                  Text("Comments").liveText(.strong).lineLimit(1).minimumScaleFactor(0.7)
                  if let count { Text(verbatim: count).liveText(.detail).foregroundStyle(.secondary) }
                }
              }
              line
                .liveText(.text)
                .foregroundStyle(.secondary)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? 4 : isShort ? 1 : 2)
                .multilineTextAlignment(.leading)
                .overlay(alignment: .leading) {
                  if isWaiting { TypeTypeSkeleton(cornerRadius: 5).frame(width: 190, height: 14) }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.up")
              .liveText(.detail).fontWeight(.semibold)
              .foregroundStyle(.tertiary)
              .accessibilityHidden(true)
          }
          .padding(.horizontal, LiveSpace.small)
          .padding(.vertical, isShort ? 0 : LiveSpace.small)
          .frame(minHeight: isShort ? LiveTarget.minimum : 72)
          .fixedSize(horizontal: false, vertical: true)
          .background(.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous))
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Comments"))
        .accessibilityValue(line)
        .accessibilityHint("Opens the comments under the video")
        .accessibilityIdentifier("live.video.comments.open")
      }
    }
    .task(id: extrasEnabled) {
      guard extrasEnabled else { return }
      // Its own task: leaving the page mid-way must not leave the sheet with a cut read.
      await Task { await comments.prepare() }.value
    }
  }

  private var isWaiting: Bool { comments.state == .idle || comments.state == .loading }

  private var line: Text? {
    switch comments.state {
    case .idle, .loading: return Text(verbatim: String(repeating: "\u{2007}", count: 24))
    case .hidden, .disabled: return nil
    case .failed: return Text("Comments unavailable")
    case .loaded:
      guard let first = comments.comments.first else { return Text("There are no comments to display yet.") }
      return Text(verbatim: first.displayText.replacingOccurrences(of: "\n", with: " "))
    }
  }

  // The server only tells how many there are once the last page is read.
  private var count: String? {
    guard comments.state == .loaded, !comments.comments.isEmpty, !comments.canLoadMore else { return nil }
    return comments.comments.count.formatted()
  }
}
