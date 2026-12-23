import Foundation

// YouTube does not draw every size for every video: when the asked one is missing, a smaller one always exists.
enum LiveImageCandidates {
  private static let sizes = ["maxresdefault", "hq720", "sddefault", "hqdefault", "mqdefault"]

  static func all(for url: URL) -> [URL] {
    guard let host = url.host?.lowercased(), host.hasSuffix("ytimg.com"), !url.path.contains("vi_webp") else { return [url] }
    let name = url.deletingPathExtension().lastPathComponent
    guard let asked = sizes.firstIndex(of: name) else { return [url] }
    let folder = url.deletingLastPathComponent()
    let plain = URLComponents(url: folder, resolvingAgainstBaseURL: false).flatMap { parts -> URL? in
      var parts = parts
      parts.query = nil
      return parts.url
    } ?? folder
    return [url] + sizes[(asked + 1)...].map { plain.appendingPathComponent("\($0).jpg") }
  }
}

// A picture that failed is asked again while its place is on screen, less and less often.
enum LiveImageRetry {
  static let delays: [Duration] = [.seconds(4), .seconds(15), .seconds(45), .seconds(120)]
}
