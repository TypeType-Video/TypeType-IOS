import SwiftUI

extension Text {
  func livePageTitle() -> some View {
    font(.largeTitle.weight(.heavy))
      .fontDesign(.rounded)
      .lineLimit(2)
      .minimumScaleFactor(0.8)
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityAddTraits(.isHeader)
  }

  func livePageSectionTitle() -> some View {
    font(.title3.weight(.bold))
      .fontDesign(.rounded)
      .accessibilityAddTraits(.isHeader)
  }
}
