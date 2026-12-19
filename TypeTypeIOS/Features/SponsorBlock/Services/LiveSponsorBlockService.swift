import Foundation

protocol LiveSponsorBlockServiceProtocol {
  func segments(videoID: String, fresh: Bool) async throws -> [LiveSponsorBlockSegment]
  func identity() async throws -> String
  func saveIdentity(_ userID: String) async throws -> String
}

struct LiveSponsorBlockService: LiveSponsorBlockServiceProtocol {
  let apiClient: APIClient

  func segments(videoID: String, fresh: Bool) async throws -> [LiveSponsorBlockSegment] {
    var items = [URLQueryItem(name: "videoId", value: videoID)]
    if fresh { items.append(URLQueryItem(name: "fresh", value: "true")) }
    let endpoint = APIEndpoint(path: "/sponsorblock/segments", method: .get, queryItems: items, requiresAuth: true)
    return try await apiClient.request(endpoint, as: Segments.self).segments
  }

  func identity() async throws -> String {
    let endpoint = APIEndpoint(path: "/sponsorblock/identity", method: .get, requiresAuth: true)
    return try await apiClient.request(endpoint, as: Identity.self).userId
  }

  func saveIdentity(_ userID: String) async throws -> String {
    let endpoint = APIEndpoint(
      path: "/sponsorblock/identity",
      method: .put,
      body: try APIEndpoint.jsonBody(Identity(userId: userID)),
      requiresAuth: true
    )
    return try await apiClient.request(endpoint, as: Identity.self).userId
  }

  static func isValidIdentity(_ userID: String) -> Bool {
    userID.range(of: "^[A-Za-z0-9_-]{30,128}$", options: .regularExpression) != nil
  }

  private struct Segments: Decodable {
    let segments: [LiveSponsorBlockSegment]
  }

  private struct Identity: Codable {
    let userId: String
  }
}
