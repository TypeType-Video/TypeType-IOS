import Foundation

extension LiveVideoItem {
  // Shorts read from a channel feed come without any image.
  var youTubeThumbnail: URL? {
    youTubeVideoID.flatMap { URL(string: "https://i.ytimg.com/vi/\($0)/hq720.jpg") }
  }

  var youTubeVideoID: String? {
    guard let components = URLComponents(string: url), let host = components.host?.lowercased() else { return nil }
    let parts = components.path.split(separator: "/").map(String.init)
    let videoID: String?
    if host == "youtu.be" {
      videoID = parts.first
    } else if host == "youtube.com" || host.hasSuffix(".youtube.com") {
      videoID = parts.first == "shorts" ? parts.dropFirst().first : components.queryItems?.first { $0.name == "v" }?.value
    } else {
      return nil
    }
    guard let videoID, !videoID.isEmpty, videoID.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || "-_".contains($0)) }) else { return nil }
    return videoID
  }
}
