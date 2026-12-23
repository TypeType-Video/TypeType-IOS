import SwiftUI

struct LiveTakeoutGuide: View {
  private static let address = URL(
    string: "https://takeout.google.com/settings/takeout/custom/youtube,my_activity?dest=mail&frequency=once"
  )

  private let steps: [LocalizedStringKey] = [
    "Open Google Takeout.",
    "Deselect everything, then select YouTube and My Activity.",
    "Choose ZIP format and create the export.",
    "After the export is ready, add every downloaded ZIP here.",
  ]

  var body: some View {
    List {
      LiveSection {
        ForEach(steps.indices, id: \.self) { index in
          Label { Text(steps[index]) } icon: { Text(verbatim: "\(index + 1)").liveText(.title).foregroundStyle(.secondary) }
            .accessibilityElement(children: .combine)
        }
      }
      if let address = Self.address {
        Section {
          Link(destination: address) { Text("Open Google Takeout").frame(maxWidth: .infinity) }
            .liveProminentButton()
            .liveBareRow()
        }
      }
    }
    .liveGroupedList()
    .navigationTitle("How to export from YouTube")
    .navigationBarTitleDisplayMode(.inline)
  }
}
