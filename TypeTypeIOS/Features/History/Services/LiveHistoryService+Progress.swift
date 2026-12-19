import Foundation

extension LiveHistoryService {
  func updateProgress(
    videoURL: String,
    positionMS: Int64
  ) async throws {
    try await apiClient.request(
      APIEndpoint(
        path: "/progress",
        method: .put,
        queryItems: [
          URLQueryItem(name: "url", value: videoURL)
        ],
        body: try APIEndpoint.jsonBody(
          LiveProgressPayload(position: max(positionMS, 0))
        ),
        requiresAuth: true
      )
    )
  }

  // The server reads at most 200 addresses per call.
  func progress(videoURLs: [String]) async throws -> [String: Int64] {
    var positions: [String: Int64] = [:]
    for start in stride(from: 0, to: videoURLs.count, by: 200) {
      let batch = Array(videoURLs[start..<min(start + 200, videoURLs.count)])
      let items = try await apiClient.request(
        APIEndpoint(
          path: "/progress/batch",
          method: .post,
          body: try APIEndpoint.jsonBody(LiveProgressBatchPayload(videoUrls: batch)),
          requiresAuth: true
        ),
        as: [LiveProgressBatchItem].self
      )
      for item in items { positions[item.videoUrl] = max(item.position, 0) }
    }
    return positions
  }

  func progress(videoURL: String) async throws -> Int64? {
    do {
      let item = try await apiClient.request(
        APIEndpoint(
          path: "/progress",
          method: .get,
          queryItems: [
            URLQueryItem(name: "url", value: videoURL)
          ],
          requiresAuth: true
        ),
        as: LiveProgressItem.self
      )
      return max(item.position, 0)
    } catch let error as NetworkError {
      guard case .statusCode(404, _, _) = error else { throw error }
      return nil
    }
  }
}

private struct LiveProgressPayload: Encodable {
  let position: Int64
}

private struct LiveProgressItem: Decodable {
  let position: Int64
}

private struct LiveProgressBatchItem: Decodable {
  let videoUrl: String
  let position: Int64
}

private struct LiveProgressBatchPayload: Encodable {
  let videoUrls: [String]
}
