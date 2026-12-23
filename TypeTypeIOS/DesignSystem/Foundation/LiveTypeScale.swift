import SwiftUI

// Five sizes: 34, 22, 17, 15 and 13 points before the reader's own setting. Only page and section titles are rounded; everything else is the system font.
enum LiveTextStyle {
  case page
  case section
  case title
  case body
  case strong
  case text
  case detail

  var font: Font {
    switch self {
    case .page: return .system(.largeTitle, design: .rounded, weight: .heavy)
    case .section: return .system(.title2, design: .rounded, weight: .bold)
    case .title: return .headline
    case .body: return .body
    case .strong: return .subheadline.weight(.semibold)
    case .text: return .subheadline
    case .detail: return .footnote
    }
  }
}

extension View {
  func liveText(_ style: LiveTextStyle) -> some View {
    font(style.font)
  }
}

extension Text {
  func livePageTitle() -> some View {
    liveText(.page)
      .lineLimit(2)
      .minimumScaleFactor(0.8)
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityAddTraits(.isHeader)
  }

  func livePageSectionTitle() -> some View {
    liveText(.section)
      .accessibilityAddTraits(.isHeader)
  }
}
