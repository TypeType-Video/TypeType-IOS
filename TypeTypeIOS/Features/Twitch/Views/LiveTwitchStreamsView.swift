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
      LiveTwitchStreamGrid(list: list, empty: Self.emptyText(languages), identifier: identifier)
        .padding()
    }
    .background(LiveThemeBackground().ignoresSafeArea())
    .navigationTitle(title)
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) { LiveTwitchLanguageButton() }
    }
    .onChange(of: languages) { _, _ in Task { await list.restart() } }
    .refreshable { await list.reload() }
    .task { await list.prepare() }
  }
}
