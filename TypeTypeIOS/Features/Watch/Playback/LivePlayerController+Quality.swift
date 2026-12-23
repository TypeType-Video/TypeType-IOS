import Foundation

extension LivePlayerController {
  // The account's quality rules the start of a video; "Automatic" picked in the player lifts it.
  var startQuality: String {
    prefersBestQuality ? "auto" : networkQuality.quality(for: settings.defaultQuality)
  }

  var isAutomaticQuality: Bool {
    selectedVideoSourceID == nil && startQuality.first?.isNumber != true
  }

  var videoQualityLabel: String {
    let name = selectedVideoSource.map(LivePlaybackVideoCatalog.qualityLabel)
    guard isAutomaticQuality else { return name ?? String(localized: "Automatic") }
    return [String(localized: "Automatic"), name].compactMap { $0 }.joined(separator: " · ")
  }

  func selectVideoSource(_ sourceID: String?) {
    guard selectedVideoSourceID != sourceID || (sourceID == nil && !isAutomaticQuality) else { return }
    prefersBestQuality = sourceID == nil
    automaticLimit = nil
    selectedVideoSourceID = sourceID
    let source = availableVideoSources.first {
      $0.selectionID == sourceID
    }
    selectedVideoItag = source.flatMap {
      $0.itag > 0 ? $0.itag : nil
    }
    reconsiderHighResolution(for: source)
    restartAtCurrentPosition()
  }

  var selectedVideoResolution: Int? { selectedVideoSource?.effectiveHeight }

  private var selectedVideoSource: LivePlaybackVideoSource? {
    guard let selectedID = selectedVideoSourceID ?? preparation?.video?.selectionID else { return nil }
    return availableVideoSources.first { $0.selectionID == selectedID }
  }

  func selectVideoResolution(_ height: Int?) {
    guard let height else {
      selectVideoSource(nil)
      return
    }
    let candidates = availableVideoSources.filter {
      $0.effectiveHeight == height
    }
    guard let best = candidates.max(by: {
      ($0.bitrate ?? 0) < ($1.bitrate ?? 0)
    }) else {
      return
    }
    selectVideoSource(best.selectionID)
  }
}
