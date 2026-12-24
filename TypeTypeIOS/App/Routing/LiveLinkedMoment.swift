import Foundation

// The moment a video link points at: t=83, t=83s, t=1m23s, t=1h2m3s, or start=83.
enum LiveLinkedMoment {
  static func seconds(in address: String) -> TimeInterval? {
    let query = URLComponents(string: address)?.queryItems ?? []
    let raw = ["t", "start"].lazy.compactMap { name in query.first { $0.name == name }?.value }.first
    guard let raw, let match = raw.lowercased().wholeMatch(of: /(?:(\d{1,3})h)?(?:(\d{1,3})m)?(?:(\d{1,5})s?)?/) else { return nil }
    let parts = [match.1, match.2, match.3].map { $0.flatMap { TimeInterval($0) } }
    guard parts.contains(where: { $0 != nil }) else { return nil }
    return (parts[0] ?? 0) * 3_600 + (parts[1] ?? 0) * 60 + (parts[2] ?? 0)
  }
}

extension LivePlaybackCoordinator {
  // A link to a moment of the video on screen moves it there instead of loading it again.
  func open(linked video: LiveVideoItem) {
    let moment = LiveLinkedMoment.seconds(in: video.url)
    if let currentVideo, let id = video.youTubeVideoID, id == currentVideo.youTubeVideoID {
      open(currentVideo, at: moment)
    } else {
      open(video, at: moment)
    }
  }
}
