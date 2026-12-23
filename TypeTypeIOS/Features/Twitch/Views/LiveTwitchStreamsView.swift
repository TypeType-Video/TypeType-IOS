import SwiftUI

struct LiveTwitchStreamsView: View {
  let title: Text
  let identifier: String
  @StateObject private var list: LiveTwitchPagedList<LiveTwitchStream>
  @AppStorage(LiveTwitchLanguages.storageKey) private var languages = ""

  static func emptyText(_ languages: String) -> LocalizedStringKey {
    LiveTwitchLanguages.chosen(languages).isEmpty ? "No live right now." : "No live in these languages right now."
  }

  init(title: Text, identifier: String, load: @escaping (String?) async throws -> LiveTwitchPage<LiveTwitchStream>) {
    self.title = title
    self.identifier = identifier
    _list = StateObject(wrappedValue: LiveTwitchPagedList(load: load))
  }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: LiveSpace.tight) {
        LiveTwitchLanguageButton()
        LiveTwitchStreamGrid(list: list, empty: Self.emptyText(languages), identifier: identifier)
      }
      .padding(.horizontal, LiveSpace.regular)
      .padding(.bottom, LiveSpace.wide)
    }
    .liveThemedPage()
    .navigationTitle(title)
    .navigationBarTitleDisplayMode(.inline)
    .onChange(of: languages) { _, _ in Task { await list.restart() } }
    .refreshable { await list.reload() }
    .task { await list.prepare() }
  }
}
