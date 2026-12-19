import Foundation

// Times are in milliseconds, as the instance and SponsorBlock exchange them.
struct LiveSponsorBlockSegment: Decodable, Equatable, Identifiable {
  let startTime: Double
  let endTime: Double
  let category: String
  let action: String
  let uuid: String?

  var id: String { uuid ?? "\(category):\(startTime):\(endTime)" }
  var isPoint: Bool { action == "poi" }

  func isSame(as other: Self) -> Bool {
    if let uuid, let known = other.uuid { return uuid == known }
    return category == other.category && startTime == other.startTime && endTime == other.endTime
  }
}

enum LiveSponsorBlockVote: String {
  case up = "1"
  case down = "0"
  case none = "20"
}

struct LiveSponsorBlockDraft: Equatable {
  static let highlight = "poi_highlight"
  // Whole-video labels and chapters follow other rules on SponsorBlock: they cannot be sent as a skipped segment.
  static let categories = [
    "sponsor", "selfpromo", "interaction", "intro", "outro", "preview", "filler", "music_offtopic", highlight,
  ]

  let startMS: Double
  let endMS: Double
  let category: String

  init?(start: String, end: String, category: String, duration: TimeInterval) {
    let isPoint = category == Self.highlight
    guard let start = LiveSponsorBlockTime.milliseconds(start),
      let end = isPoint ? start : LiveSponsorBlockTime.milliseconds(end)
    else { return nil }
    // The length shown for a video is rounded to the second.
    guard isPoint || end > start, duration <= 0 || end <= (duration + 1) * 1_000 else { return nil }
    startMS = start
    endMS = end
    self.category = category
  }

  func segment(uuid: String?) -> LiveSponsorBlockSegment {
    LiveSponsorBlockSegment(
      startTime: startMS,
      endTime: endMS,
      category: category,
      action: category == Self.highlight ? "poi" : "skip",
      uuid: uuid
    )
  }
}

enum LiveSponsorBlockTime {
  static func milliseconds(_ text: String) -> Double? {
    let parts = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
      .split(separator: ":", omittingEmptySubsequences: false)
    guard (1...3).contains(parts.count), let last = parts.last, let seconds = number(last, allowsFraction: true) else { return nil }
    guard parts.count == 1 || seconds < 60 else { return nil }
    var total = seconds
    for (index, part) in parts.dropLast().reversed().enumerated() {
      guard let value = number(part, allowsFraction: false), index > 0 || parts.count < 3 || value < 60 else { return nil }
      total += value * (index == 0 ? 60 : 3_600)
    }
    return (total * 1_000).rounded()
  }

  static func text(_ milliseconds: Double) -> String {
    let total = Int(max(milliseconds, 0).rounded())
    let (hours, minutes, seconds) = (total / 3_600_000, total / 60_000 % 60, total / 1_000 % 60)
    let clock = hours > 0
      ? String(format: "%d:%02d:%02d", hours, minutes, seconds)
      : String(format: "%d:%02d", minutes, seconds)
    let rest = total % 1_000
    return rest == 0 ? clock : clock + String(format: ".%03d", rest)
  }

  private static func number(_ text: Substring, allowsFraction: Bool) -> Double? {
    guard !text.isEmpty, text.allSatisfy({ $0.isASCII && ($0.isNumber || (allowsFraction && $0 == ".")) }) else { return nil }
    return Double(text)
  }
}
