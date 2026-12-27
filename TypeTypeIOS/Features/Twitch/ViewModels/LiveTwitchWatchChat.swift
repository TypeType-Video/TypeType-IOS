import Foundation

// One chat for the whole visit: turning the phone moves it beside the picture without losing a message or the draft.
@MainActor
final class LiveTwitchWatchChat: ObservableObject {
  enum Talk {
    case live(LiveTwitchChatViewModel)
    case replay(LiveTwitchVodChatViewModel)
  }

  @Published private(set) var talk: Talk?
  @Published var linksAccount = false
  // Counts the closings of the link sheet: the follow button then reads the account again.
  @Published private(set) var linkVisits = 0

  static func isOffered(for video: LiveVideoItem, isLive: Bool, dependencies: AppDependencies) -> Bool {
    guard dependencies.twitchAccountService != nil else { return false }
    switch video.twitchLink {
    case .channel: return isLive && dependencies.twitchChatService != nil
    case .video: return true
    default: return false
    }
  }

  func run(for video: LiveVideoItem, isLive: Bool, dependencies: AppDependencies) async {
    guard Self.isOffered(for: video, isLive: isLive, dependencies: dependencies),
      let service = dependencies.twitchAccountService
    else { return }
    switch video.twitchLink {
    case let .channel(login):
      if case let .live(model) = talk { return await model.run() }
      guard let chatService = dependencies.twitchChatService else { return }
      let model = LiveTwitchChatViewModel(
        login: login, chatService: chatService, service: service, signedIn: dependencies.hasPersistentAccount
      )
      talk = .live(model)
      await model.run()
    case let .video(id):
      // The channel, and with it the emotes, can be known only once the stream has answered.
      if case let .replay(model) = talk, model.login == video.twitchOwnerLogin { return await model.loadAssets() }
      let model = LiveTwitchVodChatViewModel(videoID: id, login: video.twitchOwnerLogin, service: service)
      talk = .replay(model)
      await model.loadAssets()
    default:
      break
    }
  }

  func finishLinking() {
    linkVisits += 1
    if case let .live(model) = talk { Task { await model.loadAccount() } }
  }
}
