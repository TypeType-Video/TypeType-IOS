import SwiftUI

struct LiveTwitchStreamGrid: View {
  @ObservedObject var list: LiveTwitchPagedList<LiveTwitchStream>
  let empty: LocalizedStringKey
  let identifier: String
  var excludedID: String?
  @Environment(\.liveTwitchPlay) private var play
  @Environment(\.horizontalSizeClass) private var sizeClass

  var body: some View {
    LiveTwitchPagedContent(list: list, empty: empty, identifier: identifier) { items in
      let shown = items.filter { $0.id != excludedID }
      if sizeClass == .regular {
        LazyVGrid(
          columns: [GridItem(.adaptive(minimum: 300), spacing: LiveSpace.regular, alignment: .top)], spacing: LiveSpace.wide
        ) {
          ForEach(shown) { card($0, .large) }
        }
      } else {
        LazyVStack(alignment: .leading, spacing: LiveSpace.wide) {
          ForEach(Array(shown.enumerated()), id: \.element.id) { place, stream in
            card(stream, LiveFeedRhythm.format(at: place))
          }
        }
      }
    }
  }

  private func card(_ stream: LiveTwitchStream, _ format: LiveVideoCard.Format) -> some View {
    Button { play(LiveTwitchPlayback.item(live: stream)) } label: { LiveTwitchStreamCard(stream: stream, format: format) }
      .buttonStyle(.plain)
  }
}

struct LiveTwitchPagedContent<Item: Identifiable & Decodable, Content: View>: View where Item.ID: Hashable {
  @ObservedObject var list: LiveTwitchPagedList<Item>
  let empty: LocalizedStringKey
  let identifier: String
  @ViewBuilder let content: ([Item]) -> Content

  var body: some View {
    switch list.state {
    case .idle, .loading:
      TypeTypeSkeletonList(count: 4, scrolls: false)
    case let .failed(message):
      LiveTwitchMessage(text: Text(message)) {
        Task { await list.reload() }
      }
    case .loaded:
      if list.items.isEmpty {
        LiveTwitchMessage(text: Text(empty), retry: nil)
      } else {
        VStack(spacing: LiveSpace.small) {
          if let failure = list.refreshFailure { LiveTwitchRefreshFailure(message: failure) }
          content(list.items)
          LiveIncrementalLoadingTrigger(
            canLoadMore: list.canLoadMore,
            isLoading: list.isLoadingMore,
            hasFailed: list.moreFailed,
            label: "Loading more",
            identifier: identifier,
            retry: { Task { await list.loadMore(retrying: true) } }
          ) {
            Task { await list.loadMore() }
          }
        }
      }
    }
  }
}

struct LiveTwitchRefreshFailure: View {
  let message: String

  var body: some View {
    Label { Text(verbatim: message) } icon: { Image(systemName: "exclamationmark.triangle") }
      .liveText(.detail)
      .foregroundStyle(.secondary)
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityElement(children: .combine)
      .accessibilityIdentifier("live.twitch.refresh-failed")
  }
}

struct LiveTwitchMessage: View {
  let text: Text
  let retry: (() -> Void)?

  var body: some View {
    VStack(spacing: LiveSpace.small) {
      LiveLittleTelevision(state: retry == nil ? .testCard : .snow, size: 72)
      text
        .liveText(.text)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
      if let retry {
        Button("Try again", action: retry).liveProminentButton()
      }
    }
    .frame(maxWidth: .infinity, minHeight: 180)
    .padding(.horizontal)
  }
}
