import Foundation

// A TV names a video its own way: a short link, a Shorts address or the page of the instance are all the same video.
enum LiveRemoteVideoIdentity {
  static func matches(_ first: String, _ second: String) -> Bool {
    key(first) == key(second)
  }

  static func key(_ link: String) -> String {
    guard let components = URLComponents(string: link), let url = components.url, let host = components.host?.lowercased() else { return link }
    let parts = components.path.split(separator: "/").map(String.init)
    let query = { (name: String) in components.queryItems?.first { $0.name == name }?.value }
    if let twitch = LiveTwitchLink.target(for: url) { return "twitch:\(twitch.id)" }
    if host == "youtu.be", let id = parts.first { return "youtube:\(id)" }
    if isHost(host, "youtube.com") || isHost(host, "youtube-nocookie.com") {
      if let id = query("v") { return "youtube:\(id)" }
      if parts.count == 2, ["shorts", "live", "embed"].contains(parts[0]) { return "youtube:\(parts[1])" }
    }
    if isHost(host, "nicovideo.jp") || host == "nico.ms", let id = parts.last { return "niconico:\(id)" }
    if isHost(host, "bilibili.com"), host != "live.bilibili.com", parts.count >= 2, parts[0] == "video" {
      return "bilibili:\(parts[1]):\(query("p") ?? "1")"
    }
    let site = host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    return "\(site)/\(parts.joined(separator: "/"))?\(components.query ?? "")"
  }

  private static func isHost(_ host: String, _ domain: String) -> Bool {
    host == domain || host.hasSuffix("." + domain)
  }
}
