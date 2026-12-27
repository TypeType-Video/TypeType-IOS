import Foundation

extension LiveHistoryItem {
  func timeLeft(locale: Locale = .current) -> String {
    guard let left = left(locale: locale) else { return String(localized: "Less than a minute left") }
    return String(localized: "\(left) left to watch")
  }

  // For the corner of a thumbnail.
  func shortTimeLeft(locale: Locale = .current) -> String {
    String(localized: "\(left(locale: locale, width: .narrow) ?? "< 1 min") to go")
  }

  private func left(locale: Locale, width: Duration.UnitsFormatStyle.UnitWidth = .abbreviated) -> String? {
    let seconds = max(duration - progress, 0)
    guard seconds >= 60 else { return nil }
    return Duration.seconds(seconds)
      .formatted(.units(allowed: [.hours, .minutes], width: width).locale(locale))
  }
}
