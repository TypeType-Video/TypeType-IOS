import Combine
import Foundation

@MainActor
final class LiveVideoEngagementViewModel: ObservableObject {
  @Published private(set) var isSubscribed = false
  @Published private(set) var isLoading = false
  // Until the server answers, "Subscribe" would be a guess.
  @Published private(set) var isKnown = false
  @Published private(set) var isChanging = false
  @Published private(set) var message: String?

  let video: LiveVideoItem
  let allowsSubscription: Bool
  private let service: LiveSubscriptionsServiceProtocol
  private var didPrepare = false

  init(
    video: LiveVideoItem,
    allowsSubscription: Bool,
    service: LiveSubscriptionsServiceProtocol
  ) {
    self.video = video
    self.allowsSubscription = allowsSubscription
    self.service = service
  }

  var canSubscribe: Bool {
    allowsSubscription && !video.uploaderURL.isEmpty
  }

  func prepare() async {
    guard canSubscribe, !didPrepare else { return }
    didPrepare = true
    isLoading = true
    defer {
      isLoading = false
      isKnown = true
    }
    do {
      let subscriptions = try await service.subscriptions()
      isSubscribed = subscriptions.contains {
        LiveChannelURLCanonicalizer.identity($0.channelURL)
          == LiveChannelURLCanonicalizer.identity(video.uploaderURL)
      }
    } catch {
      didPrepare = false
    }
  }

  func toggleSubscription() async {
    guard canSubscribe, !isChanging else { return }
    isChanging = true
    message = nil
    defer { isChanging = false }
    do {
      if isSubscribed {
        try await service.unsubscribe(
          channelURL: LiveChannelURLCanonicalizer.canonicalize(video.uploaderURL)
        )
        isSubscribed = false
        message = String(localized: "Unsubscribed from \(video.uploaderName).")
      } else {
        _ = try await service.subscribe(
          channelURL: LiveChannelURLCanonicalizer.canonicalize(video.uploaderURL),
          name: video.uploaderName,
          avatarURL: video.uploaderAvatarURL
        )
        isSubscribed = true
        message = String(localized: "Subscribed to \(video.uploaderName).")
      }
    } catch {
      message = (error as? LocalizedError)?.errorDescription
        ?? String(localized: "Subscription could not be updated.")
    }
  }

  private func normalized(_ value: String) -> String {
    LiveChannelURLCanonicalizer.identity(value)
  }
}
