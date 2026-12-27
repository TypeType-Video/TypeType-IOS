import Foundation

enum LiveTwitchRoute: Hashable {
  case channel(String)
  case game(slug: String, name: String)
  case tag(String)
  case linkAccount
}

enum LiveTwitchFormat {
  static func count(_ value: Int) -> String {
    Int64(value).formatted(.number.notation(.compactName))
  }

  static func clock(_ seconds: TimeInterval) -> String {
    LiveVideoMetadataFormatter.duration(Int64(max(seconds, 0).rounded()))
  }

  static func date(_ iso: String) -> Date? {
    ISO8601DateFormatter().date(from: iso)
  }

  // Hours and minutes: seconds would only make the eye wait for the next one.
  static func elapsed(since iso: String, now: Date = .now) -> String? {
    guard let start = date(iso), now > start else { return nil }
    let minutes = Int(now.timeIntervalSince(start) / 60)
    let units: Set<Duration.UnitsFormatStyle.Unit> = minutes < 60 ? [.minutes] : [.hours, .minutes]
    return Duration.seconds(minutes * 60).formatted(.units(allowed: units, width: .narrow))
  }

  // "4 h 05" where every letter counts.
  static func shortElapsed(since iso: String, now: Date = .now) -> String? {
    guard let start = date(iso), now > start else { return nil }
    let minutes = Int(now.timeIntervalSince(start) / 60)
    return minutes < 60 ? "\(minutes) min" : "\(minutes / 60) h " + String(format: "%02d", minutes % 60)
  }

  static func videoDetail(views: Int, created: String) -> String {
    let watched = String(localized: "\(count(views)) views")
    guard let date = date(created) else { return watched }
    return watched + " · " + date.formatted(.relative(presentation: .named))
  }
}
