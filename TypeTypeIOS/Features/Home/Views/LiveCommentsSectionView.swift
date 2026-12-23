import SwiftUI

struct LiveCommentsSectionView: View, Equatable {
  @Environment(\.themePalette) var palette
  let session: LiveCommentsSession
  let onChannel: (String) -> Void
  let onSeekTimestamp: (Double) -> Void
  let onOpenURL: (URL) -> Void

  @ObservedObject var viewModel: LiveCommentsViewModel
  @ObservedObject var search: LiveCommentSearchViewModel

  init(
    session: LiveCommentsSession,
    onChannel: @escaping (String) -> Void,
    onSeekTimestamp: @escaping (Double) -> Void,
    onOpenURL: @escaping (URL) -> Void
  ) {
    self.session = session
    self.onChannel = onChannel
    self.onSeekTimestamp = onSeekTimestamp
    self.onOpenURL = onOpenURL
    viewModel = session.comments
    search = session.search
  }

  // The watch page redraws on every player tick; the comments only change with their own state, so a redraw of
  // the page must not walk every loaded comment again.
  static func == (lhs: Self, rhs: Self) -> Bool {
    lhs.session === rhs.session
  }

  var body: some View {
    content
    .modifier(LiveCommentTranslationModifier(translations: viewModel.translations))
    // Its own task: leaving the tab during the first read must not cut it.
    .task { await Task { await viewModel.prepare() }.value }
    .onDisappear { session.voice.stop() }
    .accessibilityIdentifier("live.comments.section")
  }

  @ViewBuilder
  private var content: some View {
    switch viewModel.state {
    case .idle, .loading:
      VStack(alignment: .leading, spacing: LiveSpace.small) {
        ForEach(0..<4, id: \.self) { _ in
          HStack(alignment: .top, spacing: LiveSpace.small) {
            TypeTypeSkeleton(cornerRadius: LiveRadius.card)
              .frame(width: 36, height: 36)
            VStack(alignment: .leading, spacing: LiveSpace.tight) {
              TypeTypeSkeleton(cornerRadius: 4)
                .frame(width: 120, height: 10)
              TypeTypeSkeleton(cornerRadius: 4)
                .frame(height: 10)
              TypeTypeSkeleton(cornerRadius: 4)
                .frame(width: 220, height: 10)
            }
          }
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.top, LiveSpace.hair)
      .accessibilityLabel("Loading comments")
    case .hidden:
      statusCard(
        title: "Hidden by your settings",
        message: Text("Comments and danmaku are disabled in your TypeType preferences."),
        systemImage: "eye.slash"
      ) {
        Button("Show for this video") {
          Task { await viewModel.reload(ignoringPreference: true) }
        }
      }
    case .disabled:
      statusCard(
        title: "Comments unavailable",
        message: Text("Comments are disabled for this video."),
        systemImage: "text.bubble"
      )
    case let .failed(message):
      statusCard(
        title: "Comments unavailable",
        message: Text(verbatim: message),
        systemImage: "wifi.exclamationmark"
      ) {
        Button("Try again") {
          Task { await viewModel.reload() }
        }
      }
    case .loaded:
      if viewModel.comments.isEmpty {
        statusCard(
          title: "No comments",
          message: Text("There are no comments to display yet."),
          systemImage: "bubble.left"
        )
      } else {
        VStack(alignment: .leading, spacing: LiveSpace.small) {
          searchField
          if search.isActive {
            searchResults
          } else {
            commentList
          }
        }
      }
    }
  }
}
