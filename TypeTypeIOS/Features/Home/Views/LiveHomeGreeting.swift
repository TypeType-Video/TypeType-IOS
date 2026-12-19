import SwiftUI

// The compact toolbar hides the page title (see `titleToolbar`); the feed opens with a greeting instead, so the page
// keeps a clear heading without fighting the trailing toolbar buttons.
struct LiveHomeGreeting: View {
  let user: AuthUser?
  var now: Date = .now

  var body: some View {
    Text(greeting)
      .font(.largeTitle.weight(.heavy))
      .fontDesign(.rounded)
      .lineLimit(2)
      .minimumScaleFactor(0.8)
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityAddTraits(.isHeader)
      .accessibilityIdentifier("live.home.greeting")
  }

  private var greeting: String {
    let hour = Calendar.current.component(.hour, from: now)
    let name = user.flatMap { $0.id.hasPrefix("guest:") ? nil : $0.publicUsername }
      .flatMap { $0.isEmpty ? nil : $0 }
    switch hour {
    case 5..<12:
      return name.map { String(localized: "Good morning, \($0)") } ?? String(localized: "Good morning")
    case 12..<18:
      return name.map { String(localized: "Good afternoon, \($0)") } ?? String(localized: "Good afternoon")
    default:
      return name.map { String(localized: "Good evening, \($0)") } ?? String(localized: "Good evening")
    }
  }
}

extension Text {
  func liveHomeSectionTitle() -> some View {
    font(.title3.weight(.bold))
      .fontDesign(.rounded)
      .accessibilityAddTraits(.isHeader)
  }
}
