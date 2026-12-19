import Foundation

protocol LiveShortsServiceProtocol {
  func recommendations(serviceID: Int, cursor: String?) async throws -> HomeRecommendationsPage
}

struct LiveShortsService: LiveShortsServiceProtocol {
  let apiClient: APIClient

  func recommendations(serviceID: Int, cursor: String?) async throws -> HomeRecommendationsPage {
    var items = [
      URLQueryItem(name: "service", value: String(serviceID)),
      URLQueryItem(name: "limit", value: "30"),
      URLQueryItem(name: "intent", value: "auto"),
    ]
    if let cursor, !cursor.isEmpty { items.append(URLQueryItem(name: "cursor", value: cursor)) }
    return try await apiClient.request(
      APIEndpoint(path: "/recommendations/shorts", method: .get, queryItems: items, requiresAuth: true),
      as: HomeRecommendationsPage.self
    )
  }
}
