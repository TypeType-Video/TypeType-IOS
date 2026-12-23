import SwiftUI

extension Text {
  func liveSettingsFooter() -> some View {
    self
      .liveText(.detail)
      .foregroundStyle(.secondary)
      .frame(maxWidth: .infinity, alignment: .leading)
  }
}
