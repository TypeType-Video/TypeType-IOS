import Foundation

extension LiveShortsFeed {
  // Recommendations first; an account they know nothing about yet gets the Shorts of its subscriptions.
  static func recommended(_ dependencies: AppDependencies) -> LiveShortsFeed {
    let service = dependencies.shortsService
    let selection = dependencies.serviceSelection
    let subscriptions = dependencies.subscriptionsService
    return LiveShortsFeed(settingsService: dependencies.settingsService) { cursor in
      if case let .subscriptions(page) = cursor { return try await subscribed(subscriptions, page: page) }
      var known: String?
      if case let .recommendations(value) = cursor { known = value }
      guard let service else { return Page(shorts: [], next: nil) }
      let page = try await service.recommendations(serviceID: selection.homeServiceID, cursor: known)
      if cursor == nil, !page.items.contains(where: isShort) {
        return try await subscribed(subscriptions, page: nil)
      }
      let next = page.hasMore ? page.nextCursor.map(Cursor.recommendations) : nil
      return Page(shorts: page.items, next: next)
    }
  }

  static func subscribed(_ dependencies: AppDependencies, shorts: [LiveVideoItem], nextPage: String?) -> LiveShortsFeed {
    let subscriptions = dependencies.subscriptionsService
    return LiveShortsFeed(
      settingsService: dependencies.settingsService,
      shorts: shorts,
      next: nextPage.map(Cursor.subscriptions)
    ) { cursor in
      guard case let .subscriptions(page) = cursor else { return try await subscribed(subscriptions, page: nil) }
      return try await subscribed(subscriptions, page: page)
    }
  }

  private static func subscribed(_ service: LiveSubscriptionsServiceProtocol, page: String?) async throws -> Page {
    let page = try await service.feed(nextPage: page, filter: .shorts)
    return Page(shorts: page.videos, next: page.nextPage.map(Cursor.subscriptions))
  }
}
