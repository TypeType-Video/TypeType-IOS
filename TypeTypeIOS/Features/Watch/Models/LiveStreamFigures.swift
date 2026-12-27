import Foundation

// What the player measures of a live while it plays. A figure nobody measured stays nil and is not shown.
struct LiveStreamFigures: Equatable {
  var delay: TimeInterval?
  var lines: Int?
  var frameRate: Int?
  var bitsPerSecond: Double?
  var ahead: TimeInterval?

  // The broadcaster stamps the stream with the time of day. A clock set wrong on either side gives nonsense.
  static func delay(playing date: Date?, now: Date) -> TimeInterval? {
    guard let date else { return nil }
    let delay = now.timeIntervalSince(date)
    return (0...600).contains(delay) ? delay : nil
  }

  static func bitsPerSecond(bytes: Int64, mediaSeconds: TimeInterval) -> Double? {
    guard bytes > 0, mediaSeconds.isFinite, mediaSeconds > 0 else { return nil }
    return Double(bytes) * 8 / mediaSeconds
  }

  static func ahead(of position: TimeInterval, loaded: [ClosedRange<TimeInterval>]) -> TimeInterval? {
    loaded.first { $0.contains(position) }.map { $0.upperBound - position }
  }
}

extension LiveStreamFigures {
  var delayText: String? { delay.map(Self.seconds) }
  var aheadText: String? { ahead.map(Self.seconds) }

  var pictureText: String? {
    guard let lines else { return nil }
    guard let frameRate else { return "\(lines)p" }
    return String(localized: "\(lines)p, \(frameRate) fps")
  }

  var bitrateText: String? {
    bitsPerSecond.map { String(localized: "\(($0 / 1_000_000).formatted(.number.precision(.fractionLength(1)))) Mbit/s") }
  }

  private static func seconds(_ value: TimeInterval) -> String {
    guard value < 60 else {
      return Duration.seconds(Int(value)).formatted(.units(allowed: [.minutes, .seconds], width: .abbreviated))
    }
    return Duration.seconds(value)
      .formatted(.units(allowed: [.seconds], width: .abbreviated, fractionalPart: .show(length: 1)))
  }
}
