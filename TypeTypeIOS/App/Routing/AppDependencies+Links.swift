import Foundation

extension AppDependencies {
  @MainActor
  func destination(of url: URL) async -> LiveMediaLinkDestination? {
    var target = url
    if LiveShortLinkService.code(of: url) != nil, let shortLinkService {
      target = await shortLinkService.resolve(url)
    }
    return LiveMediaLinkResolver.destination(
      for: target, serverURL: serverStore.selectedServer()?.baseURL, plugins: serviceSelection.services
    )
  }

  @MainActor
  func openChannel(_ url: String) {
    if !url.isEmpty { linkRouter.openChannel(url) }
  }

  // A guest has no subscriptions, playlists or likes to keep.
  var hasPersistentAccount: Bool {
    guard let serverID = serverStore.selectedServerID() else { return false }
    return sessionStore.session(forServerID: serverID)?.accountIdentifier != nil
  }
}
