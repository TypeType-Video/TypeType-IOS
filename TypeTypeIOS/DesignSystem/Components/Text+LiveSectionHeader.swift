import SwiftUI

extension Text {
  func liveSectionHeader() -> some View {
    self
      .liveText(.strong)
      .textCase(nil)
      .foregroundStyle(.secondary)
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.top, LiveSpace.hair)
      .padding(.bottom, LiveSpace.tight)
  }
}
