import SwiftUI

enum LiveRoute: Hashable, Identifiable {
  case channel(String)
  case playlist(LivePlaylistResult)
  case twitch(LiveTwitchLink)

  var id: Self { self }
}

// Channels and playlists asked for by the player, a comment or another app open in the tab on screen: the video
// shrinks to its bar and goes on playing.
@MainActor
final class LiveLinkRouter: ObservableObject {
  typealias Resolver = (URL) async -> LiveMediaLinkDestination?

  @Published private(set) var pending: LiveRoute?
  @Published var orphan: LiveRoute?
  private let resolve: Resolver
  private let play: (LiveVideoItem) -> Void
  private let makeRoom: () -> Void
  private let askToLeave: (URL) -> Void
  private var opening: Task<Void, Never>?
  private var wait: Task<Void, Never>?

  init(
    resolve: @escaping Resolver, play: @escaping (LiveVideoItem) -> Void, makeRoom: @escaping () -> Void,
    askToLeave: @escaping (URL) -> Void
  ) {
    self.resolve = resolve
    self.play = play
    self.makeRoom = makeRoom
    self.askToLeave = askToLeave
  }

  // A sheet closes only for what opens in the app: it stays under the question asked before leaving.
  func open(_ url: URL, closing closeSheet: @escaping () -> Void = {}) {
    opening?.cancel()
    opening = Task {
      let destination = await resolve(url)
      guard !Task.isCancelled else { return }
      guard let destination else { return askToLeave(url) }
      closeSheet()
      open(destination)
    }
  }

  func open(_ destination: LiveMediaLinkDestination) {
    switch destination {
    case let .video(video): play(video)
    case let .channel(url): show(.channel(url))
    case let .playlist(playlist): show(.playlist(playlist))
    case let .twitch(link): show(.twitch(link))
    }
  }

  func show(_ route: LiveRoute) {
    makeRoom()
    pending = route
    wait?.cancel()
    // A page that takes no route, such as the settings, lets it open above.
    wait = Task { [weak self] in
      try? await Task.sleep(for: .milliseconds(500))
      guard !Task.isCancelled, let self, let left = take() else { return }
      orphan = left
    }
  }

  func openChannel(_ url: String) {
    if let link = URL(string: url).flatMap(LiveTwitchLink.target(for:)) {
      show(.twitch(link))
    } else {
      show(.channel(url))
    }
  }

  func take() -> LiveRoute? {
    defer { pending = nil }
    return pending
  }
}

struct LiveRouteView: View {
  let route: LiveRoute
  let dependencies: AppDependencies

  var body: some View {
    switch route {
    case let .channel(url): LiveChannelView(channelURL: url, dependencies: dependencies)
    case let .playlist(playlist): LivePublicPlaylistView(playlist: playlist, dependencies: dependencies)
    case let .twitch(link): LiveTwitchLinkView(link: link, dependencies: dependencies)
    }
  }
}

private struct LiveRoutingKey: EnvironmentKey {
  static let defaultValue: AppDependencies? = nil
}

extension EnvironmentValues {
  var liveRouting: AppDependencies? {
    get { self[LiveRoutingKey.self] }
    set { self[LiveRoutingKey.self] = newValue }
  }
}

extension View {
  // On every page of a navigation stack: the one on screen takes the route.
  func liveRoutes() -> some View {
    modifier(LiveRoutes())
  }
}

private struct LiveRoutes: ViewModifier {
  @Environment(\.liveRouting) private var dependencies

  func body(content: Content) -> some View {
    if let dependencies {
      content.modifier(LiveRouteHost(router: dependencies.linkRouter, dependencies: dependencies))
    } else {
      content
    }
  }
}

private struct LiveRouteHost: ViewModifier {
  @ObservedObject var router: LiveLinkRouter
  let dependencies: AppDependencies
  @State private var isShown = false
  @State private var pushed: LiveRoute?

  func body(content: Content) -> some View {
    content
      .onAppear {
        isShown = true
        take()
      }
      .onDisappear { isShown = false }
      .onChange(of: router.pending) { take() }
      .navigationDestination(item: $pushed) { LiveRouteView(route: $0, dependencies: dependencies) }
  }

  private func take() {
    guard isShown, router.pending != nil, let route = router.take() else { return }
    pushed = route
  }
}
