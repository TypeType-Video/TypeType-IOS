import Foundation

@MainActor
final class LiveTwitchVodChatViewModel: ObservableObject {
  static let retryDelay: TimeInterval = 10

  @Published private(set) var window = LiveTwitchVodChatWindow()
  @Published private(set) var unavailable = false
  @Published private(set) var library = LiveTwitchChatLibrary()

  let videoID: String
  let login: String?
  private let service: LiveTwitchAccountServiceProtocol
  private var loading = false
  private var retryAt: Date?

  init(videoID: String, login: String?, service: LiveTwitchAccountServiceProtocol) {
    self.videoID = videoID
    self.login = login
    self.service = service
  }

  func loadAssets() async {
    guard let login else { return }
    library = await LiveTwitchChatLibrary.load(service, login: login)
  }

  func follow(position seconds: Double) async {
    guard !loading, !unavailable, retryAt.map({ $0 <= Date() }) ?? true, let request = window.request(at: seconds) else { return }
    loading = true
    defer { loading = false }
    do {
      let page = try await service.videoComments(id: videoID, request: request)
      window.apply(page, for: request, at: seconds)
      retryAt = nil
    } catch is CancellationError {
      return
    } catch {
      if LiveUserError(error) == .contentUnavailable, !window.isLoaded {
        unavailable = true
      } else {
        retryAt = Date().addingTimeInterval(Self.retryDelay)
      }
    }
  }
}
