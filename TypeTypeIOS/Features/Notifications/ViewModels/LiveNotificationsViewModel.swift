import Foundation

@MainActor
final class LiveNotificationsViewModel: ObservableObject {
  enum State: Equatable {
    case idle
    case loading
    case loaded
    case failed(String)
  }

  @Published private(set) var state = State.idle
  @Published private(set) var items: [LiveNotification] = []
  @Published private(set) var unreadCount = 0
  @Published private(set) var isLoadingMore = false
  @Published private(set) var moreFailed = false
  @Published private(set) var isMarkingRead = false
  @Published private(set) var markingReadIDs: Set<String> = []
  @Published private(set) var errorMessage: String?

  private let service: LiveNotificationsServiceProtocol
  private let notificationCenter: LiveNotificationCenter
  private var nextPage: Int?

  init(
    service: LiveNotificationsServiceProtocol,
    notificationCenter: LiveNotificationCenter
  ) {
    self.service = service
    self.notificationCenter = notificationCenter
  }

  var canLoadMore: Bool {
    nextPage != nil
  }

  func prepare() async {
    guard state == .idle else { return }
    await reload()
  }

  func reload() async {
    state = .loading
    do {
      let page = try await service.notifications(page: 0, limit: 20)
      items = unique(page.items)
      unreadCount = page.unreadCount
      notificationCenter.synchronize(unreadCount: page.unreadCount)
      nextPage = page.nextPage
      moreFailed = false
      state = .loaded
    } catch {
      state = .failed(text(for: error))
    }
  }

  func loadMore(retrying: Bool = false) async {
    guard !isLoadingMore, retrying || !moreFailed, let nextPage else { return }
    isLoadingMore = true
    moreFailed = false
    defer { isLoadingMore = false }
    do {
      let page = try await service.notifications(
        page: nextPage,
        limit: 20
      )
      let existing = Set(items.map(\.id))
      items.append(contentsOf: page.items.filter {
        !existing.contains($0.id)
      })
      unreadCount = page.unreadCount
      notificationCenter.synchronize(unreadCount: page.unreadCount)
      self.nextPage = page.nextPage
    } catch {
      moreFailed = !(error is CancellationError)
    }
  }

  func markAllRead() async {
    guard !isMarkingRead, unreadCount > 0 else { return }
    isMarkingRead = true
    defer { isMarkingRead = false }
    do {
      unreadCount = try await service.markAllRead().unreadCount
      notificationCenter.synchronize(unreadCount: unreadCount)
    } catch {
      errorMessage = text(for: error)
    }
  }

  func markReadAndOpen(_ notification: LiveNotification) -> LiveVideoItem {
    markRead(notification)
    return notification.video
  }

  func markRead(_ notification: LiveNotification) {
    guard !notification.read,
      let notificationID = notification.serverID,
      !markingReadIDs.contains(notificationID)
    else {
      return
    }

    markingReadIDs.insert(notificationID)
    let previousUnreadCount = unreadCount
    if let index = indexOf(notification) {
      items[index].read = true
      unreadCount = max(unreadCount - 1, 0)
      notificationCenter.synchronize(unreadCount: unreadCount)
    }

    Task { [weak self] in
      guard let self else { return }
      do {
        let result = try await service.markRead(
          notificationID: notificationID
        )
        unreadCount = result.unreadCount
        notificationCenter.synchronize(unreadCount: result.unreadCount)
      } catch {
        if let index = indexOf(notification) {
          items[index].read = false
        }
        unreadCount = previousUnreadCount
        notificationCenter.synchronize(unreadCount: previousUnreadCount)
        errorMessage = text(for: error)
      }
      markingReadIDs.remove(notificationID)
    }
  }

  func dismissError() {
    errorMessage = nil
  }

  private func unique(
    _ candidates: [LiveNotification]
  ) -> [LiveNotification] {
    var seen: Set<String> = []
    return candidates.filter { seen.insert($0.id).inserted }
  }

  private func indexOf(
    _ notification: LiveNotification
  ) -> Array<LiveNotification>.Index? {
    items.firstIndex { $0.id == notification.id }
  }

  private func text(for error: Error) -> String {
    (error as? LocalizedError)?.errorDescription
      ?? String(localized: "Notifications could not be loaded.")
  }
}
