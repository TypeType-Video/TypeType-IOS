import SwiftUI

struct LiveTwitchEmoteSheet: View {
  @ObservedObject var shelf: LiveTwitchEmoteShelf
  @Binding var isSearching: Bool
  let onPick: (LiveTwitchEmoteImage) -> Void
  @State private var tab = LiveTwitchEmoteTab.recent
  @State private var query = ""
  @FocusState private var searchIsFocused: Bool

  var body: some View {
    ScrollView {
      if isSearching {
        LiveTwitchEmoteGrid(sections: [.init(title: .none, emotes: shelf.catalogue.search(query))], onPick: onPick)
      } else if let shown {
        LiveTwitchEmoteGrid(sections: shelf.sections(of: shown), onPick: onPick).id(shown)
      } else {
        ProgressView().frame(maxWidth: .infinity).padding(LiveSpace.section)
      }
    }
    .scrollDismissesKeyboard(.immediately)
    .safeAreaInset(edge: .top, spacing: 0) {
      HStack(spacing: LiveSpace.tight) {
        if isSearching { search } else { tabs }
      }
      .padding(.horizontal, LiveSpace.regular)
      .padding(.top, LiveSpace.wide)
      .padding(.bottom, LiveSpace.tight)
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("live.twitch.emotes")
  }

  private var shown: LiveTwitchEmoteTab? {
    shelf.tabs.contains(tab) ? tab : shelf.tabs.first
  }

  @ViewBuilder private var tabs: some View {
    Button { isSearching = true } label: {
      Image(systemName: "magnifyingglass")
        .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(Text("Search an emote"))
    .accessibilityIdentifier("live.twitch.emotes.search")
    // Words and not the segmented control of the system: in a card, that one draws its segments without their names.
    LiveTextTabs(
      values: shelf.tabs, selection: shown ?? tab, title: Self.title, style: .title,
      identifier: { "live.twitch.emotes.tab.\($0.rawValue)" }, onSelect: { tab = $0 }
    )
    .clipped()
  }

  @ViewBuilder private var search: some View {
    LiveSearchField(
      prompt: "Search an emote", text: $query, identifier: "live.twitch.emotes.field", focus: $searchIsFocused
    )
    .onAppear { searchIsFocused = true }
    Button("Cancel") {
      query = ""
      isSearching = false
    }
    .tint(.primary)
  }

  static func title(_ tab: LiveTwitchEmoteTab) -> LocalizedStringKey {
    switch tab {
    case .recent: "Recent"
    case .channel: "Channel"
    case .twitch: "Twitch"
    case .sevenTV: "7TV"
    case .betterTTV: "BTTV"
    case .frankerFaceZ: "FFZ"
    }
  }
}

private struct LiveTwitchEmoteGrid: View {
  let sections: [LiveTwitchEmoteShelf.Section]
  let onPick: (LiveTwitchEmoteImage) -> Void
  @ScaledMetric(relativeTo: .subheadline) private var side: CGFloat = 34

  var body: some View {
    // One grid per section: an emote of both sections would leave a hole in a grid they share.
    VStack(spacing: LiveSpace.tight) {
      ForEach(sections) { section in
        if let title = Self.title(section.title) {
          Text(title)
            .liveText(.detail)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, LiveSpace.tight)
            .accessibilityAddTraits(.isHeader)
        }
        LazyVGrid(columns: columns, spacing: LiveSpace.hair) {
          ForEach(section.emotes, id: \.name) { cell($0) }
        }
      }
    }
    .padding(.horizontal, LiveSpace.regular)
    .padding(.bottom, LiveSpace.regular)
  }

  private var columns: [GridItem] {
    [GridItem(.adaptive(minimum: max(side + LiveSpace.tight, LiveTarget.minimum)), spacing: LiveSpace.hair)]
  }

  private func cell(_ emote: LiveTwitchEmoteImage) -> some View {
    Button { onPick(emote) } label: {
      LiveRemoteImage(url: emote.url, contentMode: .fit)
        .frame(width: side, height: side)
        .frame(maxWidth: .infinity, minHeight: LiveTarget.minimum)
        .contentShape(Rectangle())
    }
    .buttonStyle(LivePressStyle())
    .accessibilityLabel(Text(verbatim: emote.name))
    .accessibilityHint(Text("Adds the emote to the message."))
  }

  private static func title(_ title: LiveTwitchEmoteShelf.Section.Title) -> LocalizedStringKey? {
    switch title {
    case .none: nil
    case .recent: "Recent"
    case .channel: "From the channel"
    }
  }
}
