import Foundation

protocol LiveSponsorBlockSending {
  func submit(_ draft: LiveSponsorBlockDraft, videoID: String, duration: TimeInterval, userID: String) async throws -> LiveSponsorBlockSegment?
  func vote(_ vote: LiveSponsorBlockVote, uuid: String, videoID: String, userID: String) async throws
}

struct LiveSponsorBlockRefusal: LocalizedError, Equatable {
  let status: Int
  let message: String?

  var errorDescription: String? {
    message ?? String(localized: "SponsorBlock did not accept this.")
  }
}

// SponsorBlock counts votes and bans by IP address: sent through the instance, one abuser would ban everybody on it.
struct LiveSponsorBlockSender: LiveSponsorBlockSending {
  private static let messageLimit = 300

  let baseURL: URL
  let userAgent: String
  let session: URLSession

  init?(
    address: String = "https://sponsor.ajay.app/api",
    version: String = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0",
    session: URLSession = URLSession(configuration: .ephemeral)
  ) {
    guard let baseURL = URL(string: address) else { return nil }
    self.baseURL = baseURL
    self.session = session
    userAgent = "TypeType-iOS/\(version)"
  }

  func submit(_ draft: LiveSponsorBlockDraft, videoID: String, duration: TimeInterval, userID: String) async throws -> LiveSponsorBlockSegment? {
    let segment = draft.segment(uuid: nil)
    do {
      let data = try await post("skipSegments", [
        ("videoID", videoID),
        ("userID", userID),
        ("userAgent", userAgent),
        ("videoDuration", Self.seconds(duration * 1_000)),
        ("startTime", Self.seconds(segment.startTime)),
        ("endTime", Self.seconds(segment.endTime)),
        ("category", segment.category),
        ("actionType", segment.action),
      ])
      return draft.segment(uuid: (try? JSONDecoder().decode([Saved].self, from: data))?.first?.UUID)
    } catch let refusal as LiveSponsorBlockRefusal where refusal.status == 409 {
      // Somebody already sent exactly this one.
      return nil
    }
  }

  func vote(_ vote: LiveSponsorBlockVote, uuid: String, videoID: String, userID: String) async throws {
    _ = try await post("voteOnSponsorTime", [
      ("UUID", uuid), ("videoID", videoID), ("userID", userID), ("type", vote.rawValue),
    ])
  }

  private func post(_ path: String, _ items: [(String, String)]) async throws -> Data {
    let url = baseURL.appendingPathComponent(path).appending(queryItems: items.map { URLQueryItem(name: $0.0, value: $0.1) })
    var request = URLRequest(url: url, timeoutInterval: 20)
    request.httpMethod = "POST"
    request.httpShouldHandleCookies = false
    let (data, response) = try await session.data(for: request)
    let status = (response as? HTTPURLResponse)?.statusCode ?? 0
    guard (200..<300).contains(status) else {
      throw LiveSponsorBlockRefusal(status: status, message: Self.message(data))
    }
    return data
  }

  private static func message(_ data: Data) -> String? {
    let text = (String(data: data, encoding: .utf8) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    // A proxy in front of SponsorBlock answers with a web page, which tells the viewer nothing.
    return text.isEmpty || text.hasPrefix("<") ? nil : String(text.prefix(messageLimit))
  }

  private static func seconds(_ milliseconds: Double) -> String {
    String(format: "%.3f", locale: Locale(identifier: "en_US_POSIX"), milliseconds / 1_000)
  }

  private struct Saved: Decodable {
    let UUID: String?
  }
}
