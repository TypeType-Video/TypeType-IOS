import SwiftUI

struct LiveTabShortcuts: View {
  let tabs: [(LocalizedStringKey, LiveAuthenticatedTab)]
  let onOpen: (LiveAuthenticatedTab) -> Void
  let onSearch: () -> Void

  var body: some View {
    LiveKeyboardShortcuts {
      ForEach(Array(tabs.enumerated()), id: \.element.1) { place, tab in
        Button(tab.0) { onOpen(tab.1) }
          .keyboardShortcut(KeyEquivalent(Character(String(place + 1))), modifiers: .command)
      }
      Button("Search", action: onSearch).keyboardShortcut("f", modifiers: .command)
    }
  }
}
