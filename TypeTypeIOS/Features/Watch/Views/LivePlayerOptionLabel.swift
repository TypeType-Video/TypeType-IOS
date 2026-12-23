import SwiftUI

struct LivePlayerOptionLabel: View {
  let title: LocalizedStringKey
  let icon: String
  var detail: LocalizedStringKey?

  init(_ title: LocalizedStringKey, icon: String, detail: LocalizedStringKey? = nil) {
    self.title = title
    self.icon = icon
    self.detail = detail
  }

  var body: some View {
    Label {
      VStack(alignment: .leading, spacing: 2) {
        Text(title)
        if let detail {
          Text(detail)
            .liveText(.detail)
            .foregroundStyle(.secondary)
        }
      }
    } icon: {
      Image(systemName: icon).foregroundStyle(.secondary)
    }
  }
}
