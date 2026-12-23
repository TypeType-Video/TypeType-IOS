import Foundation

enum LiveDownloadTexts {
  static func duration(_ seconds: Int64?) -> String? {
    guard let seconds, seconds > 0 else { return nil }
    let style: Duration.TimeFormatStyle.Pattern = seconds >= 3600 ? .hourMinuteSecond : .minuteSecond
    return Duration.seconds(seconds).formatted(.time(pattern: style))
  }

  static func size(_ bytes: Int64) -> String {
    ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
  }

  static func summary(_ record: LiveManagedDownload) -> String {
    var parts = [mode(record.options.mode)]
    if let height = record.job.resolved?.height ?? record.options.height {
      parts.append(record.qualityName.flatMap { height == record.options.height ? $0 : nil } ?? "\(height)p")
    }
    if let total = record.job.totalBytes, total > 0 {
      parts.append(size(total))
    }
    return parts.joined(separator: " · ")
  }

  static func transfer(_ record: LiveManagedDownload, saved: DownloadProgress? = nil) -> String {
    switch record.state {
    case .downloading:
      return transfer(record.job) ?? record.state.title
    case .saving:
      guard let saved = saved.flatMap(saving) else { return record.state.title }
      return record.state.title + " · " + saved
    default:
      return record.state.title
    }
  }

  static func percent(_ fraction: Double) -> String {
    fraction.formatted(.percent.precision(.fractionLength(0)))
  }

  // A percentage when the length is known, otherwise how much already arrived.
  static func saving(_ progress: DownloadProgress) -> String? {
    if let fraction = progress.fraction { return percent(fraction) }
    return progress.receivedBytes > 0 ? size(progress.receivedBytes) : nil
  }

  static func transfer(_ job: LiveDownloadJob) -> String? {
    var parts: [String] = []
    if let percent = job.progressPercent {
      parts.append(Double(percent).formatted(.number) + " %")
    }
    if let speed = job.speedBytesPerSecond, speed > 0 {
      parts.append(String(localized: "\(size(speed))/s"))
    }
    if let eta = job.etaSeconds, eta > 0 {
      let left = Duration.seconds(eta).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .abbreviated, maximumUnitCount: 1))
      parts.append(String(localized: "\(left) left"))
    }
    return parts.isEmpty ? nil : parts.joined(separator: " · ")
  }

  static func mode(_ raw: String) -> String {
    switch raw {
    case LiveDownloadMode.audio.rawValue: String(localized: "Audio")
    case LiveDownloadMode.thumbnail.rawValue: String(localized: "Thumbnail")
    default: String(localized: "Video")
    }
  }
}
