import SwiftUI

struct LiveTwitchWatchPage: View {
  static let chatColumnWidth: CGFloat = 360

  @ObservedObject var controller: LivePlayerController
  @ObservedObject var chat: LiveTwitchWatchChat
  let video: LiveVideoItem
  let dependencies: AppDependencies
  let wide: Bool
  let videoSpace: CGFloat
  // The stage leaves the status bar to its pages.
  let top: CGFloat
  let scrub: LiveScrub
  let isAway: Bool
  // Full screen shows the chat beside the picture: drawn here as well, it would cost twice at every message.
  let isCovered: Bool
  let onRewind: (LiveTwitchArchive, TimeInterval) -> Void
  let onChannel: () -> Void
  let onOpenURL: (URL) -> Void

  var body: some View {
    Group {
      if wide {
        HStack(spacing: 0) {
          VStack(spacing: 0) {
            playerSpace
            ScrollView {
              VStack(alignment: .leading, spacing: 0) {
                header(isSingleLine: false)
                infos
              }
            }
          }
          if hasChat {
            Divider()
            talk.padding(.top, top).frame(width: Self.chatColumnWidth)
          }
        }
      } else {
        VStack(spacing: 0) {
          playerSpace
          header(isSingleLine: isLive)
          if hasChat {
            talk
          } else {
            ScrollView { infos }
          }
        }
      }
    }
    .environment(\.liveTwitchAccount, signedIn ? dependencies.twitchAccountService : nil)
    .sheet(isPresented: $chat.linksAccount, onDismiss: chat.finishLinking) {
      if let service = dependencies.twitchAccountService {
        NavigationStack {
          LiveTwitchLinkPage(service: service)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { chat.linksAccount = false } } }
        }
      }
    }
  }

  private func header(isSingleLine: Bool) -> some View {
    LiveTwitchWatchHeader(
      controller: controller, video: video, dependencies: dependencies, isSingleLine: isSingleLine,
      offersQueue: hasChat && !wide, linkVisits: chat.linkVisits, onRewind: onRewind, onChannel: onChannel,
      onLink: signedIn ? { chat.linksAccount = true } : nil
    )
  }

  @ViewBuilder private var talk: some View {
    if isCovered {
      Color.clear
    } else {
      LiveTwitchWatchTalk(chat: chat, controller: controller, isAway: isAway, onOpenURL: onOpenURL)
    }
  }

  @ViewBuilder private var infos: some View {
    if hasFailed, let login = video.twitchOwnerLogin, let service = dependencies.twitchService {
      LiveTwitchOffAir(login: login, service: service)
        .environment(\.liveTwitchPlay) { dependencies.playbackCoordinator.open($0) }
        .id(login)
    }
    LiveTwitchWatchInfos(controller: controller, video: video, dependencies: dependencies)
  }

  // A live has its track on the picture: under it, everything belongs to the chat.
  private var playerSpace: some View {
    VStack(spacing: 0) {
      Color.clear.frame(height: videoSpace + (hasFailed ? LiveSpace.small : 0))
      if !video.isTwitchChannel {
        LiveWatchFoot(controller: controller, scrub: scrub, showsBar: !hasFailed, onLiveRewind: onRewind)
      } else if wide {
        Color.clear.frame(height: LiveSpace.small)
      }
    }
  }

  private var signedIn: Bool { dependencies.hasPersistentAccount }

  private var hasFailed: Bool {
    guard case .failed = controller.state else { return false }
    return controller.stream == nil
  }

  private var isLive: Bool { controller.stream?.isLive == true }

  private var hasChat: Bool {
    LiveTwitchWatchChat.isOffered(for: video, isLive: isLive, dependencies: dependencies)
  }
}

extension LiveVideoItem {
  var twitchOwnerLogin: String? {
    guard case let .channel(login) = URL(string: uploaderURL).flatMap(LiveTwitchLink.target(for:)) else { return nil }
    return login
  }

  var isTwitchChannel: Bool {
    if case .channel = twitchLink { true } else { false }
  }
}
