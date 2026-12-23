import SwiftUI

// One line that says what the file will hold; the switches wait on their own page.
struct LiveBackupCategoriesLink: View {
  let categories: [LiveTypeTypeBackupCategory]
  let isOn: (LiveTypeTypeBackupCategory) -> Binding<Bool>

  private var chosen: Int { categories.filter { isOn($0).wrappedValue }.count }

  var body: some View {
    NavigationLink {
      List {
        LiveSection {
          ForEach(categories) { category in Toggle(category.title, isOn: isOn(category)) }
        } footer: {
          if chosen == 0 { Text("Select at least one category.").liveSettingsFooter() }
        }
      }
      .liveGroupedList()
      .navigationTitle("What to include")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .primaryAction) {
          Button("Select all") { categories.filter { !isOn($0).wrappedValue }.forEach { isOn($0).wrappedValue = true } }
            .disabled(chosen == categories.count)
        }
      }
    } label: {
      LabeledContent("What to include") {
        if chosen == categories.count { Text("Everything") } else { Text("\(chosen) of \(categories.count)") }
      }
    }
    .accessibilityIdentifier("live.data.categories")
  }
}
