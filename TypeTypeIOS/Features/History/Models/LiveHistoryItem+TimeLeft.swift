import Foundation

extension LiveHistoryItem {
  func timeLeft(locale: Locale = .current) -> String {
    let seconds = max(duration - progress, 0)
    guard seconds >= 60 else { return String(localized: "Less than a minute left") }
    let left = Duration.seconds(seconds)
      .formatted(.units(allowed: [.hours, .minutes], width: .abbreviated).locale(locale))
    return String(localized: "\(left) left to watch")
  }
}
