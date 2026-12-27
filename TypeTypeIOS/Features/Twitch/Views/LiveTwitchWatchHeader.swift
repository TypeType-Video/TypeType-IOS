import SwiftUI

// The title and its live figures, then the channel with the follow button. Above a chat a live keeps a single line, and
// its title waits in the menu. The buttons keep their one-line labels and the channel name gives way; at accessibility
// text sizes the buttons move under the channel instead.
struct LiveTwitchWatchHeader: View {
  @ObservedObject var controller: LivePlayerController
  let video: LiveVideoItem
  let dependencies: AppDependencies
  var isSingleLine = false
  var offersQueue = false
  let linkVisits: Int
  let onRewind: (LiveTwitchArchive, TimeInterval) -> Void
  let onChannel: () -> Void
  let onLink: (() -> Void)?
  @StateObject private var follow = LiveTwitchFollowModel()
  @Environment(\.liveTwitchAccount) private var account
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  var body: some View {
    VStack(alignment: .leading, spacing: LiveSpace.small) {
      if !isSingleLine { heading }
      if dynamicTypeSize.isAccessibilitySize {
        VStack(alignment: .leading, spacing: LiveSpace.small) {
          channel
          actions
        }
      } else {
        HStack(spacing: LiveSpace.small) {
          channel
          Spacer(minLength: 0)
          actions
        }
      }
      if follow.failed {
        Text("Twitch refused the follow.").liveText(.detail).foregroundStyle(.red)
      }
    }
    .padding(.horizontal, LiveSpace.regular)
    .padding(.top, isSingleLine ? LiveSpace.small : 0)
    .padding(.bottom, isSingleLine ? LiveSpace.hair : LiveSpace.small)
    .frame(maxWidth: .infinity, alignment: .leading)
    .task(id: "\(login ?? "")|\(linkVisits)") {
      if let login, let account { await follow.load(login: login, account: account) }
    }
  }

  private var heading: some View {
    VStack(alignment: .leading, spacing: LiveSpace.hair) {
      Text(verbatim: title)
        .liveText(.section)
        .lineLimit(2)
        .minimumScaleFactor(0.85)
        .accessibilityAddTraits(.isHeader)
      TimelineView(.periodic(from: .now, by: 60)) { context in
        LiveTwitchWatchFigures(controller: controller, video: video, now: context.date)
      }
    }
    // The chat below takes the remaining height; the header keeps its own instead of truncating to one line.
    .fixedSize(horizontal: false, vertical: true)
  }

  private var title: String { controller.stream?.title ?? video.title }

  private var channel: some View {
    Button(action: onChannel) {
      HStack(spacing: LiveSpace.small) {
        LiveTwitchAvatar(url: controller.stream?.uploaderAvatarURL ?? video.uploaderAvatarURL, size: 40)
        VStack(alignment: .leading, spacing: 2) {
          Text(verbatim: controller.stream?.uploaderName ?? video.uploaderName)
            .liveText(.strong)
            .lineLimit(1)
          if isSingleLine, let live = controller.stream?.twitchMedia?.live {
            figures(live)
          } else if let subscription = follow.subscription {
            subscribed(subscription)
          }
        }
      }
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityHint(Text("Opens the Twitch channel."))
    .accessibilityIdentifier("live.twitch.watch.channel")
  }

  private func figures(_ live: LiveTwitchStream) -> some View {
    TimelineView(.periodic(from: .now, by: 60)) { context in
      HStack(spacing: LiveSpace.hair) {
        if follow.subscription != nil { Image(systemName: "star.fill").imageScale(.small).accessibilityHidden(true) }
        // A long name of a game gives way, never the audience or the duration.
        if let game = live.game?.name {
          Text(verbatim: game)
          Text(verbatim: "·")
        }
        Text(verbatim: LiveTwitchWatchFigures.bare(live: live, now: context.date)).monospacedDigit().fixedSize()
      }
      .lineLimit(1)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(Text(verbatim: spoken(live, now: context.date)))
    }
    .liveText(.detail)
    .foregroundStyle(.secondary)
  }

  private func spoken(_ live: LiveTwitchStream, now: Date) -> String {
    [title, LiveTwitchWatchFigures.sentence(live: live, now: now), follow.subscription.map(subscriptionDescription)]
      .compactMap { $0 }
      .joined(separator: ", ")
  }

  private func subscribed(_ subscription: LiveTwitchSubscription) -> some View {
    Label { Text(verbatim: LiveTwitchChatText.subscriptionLength(subscription)) } icon: { Image(systemName: "star.fill") }
      .liveText(.detail)
      .foregroundStyle(.secondary)
      .lineLimit(1)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(Text(verbatim: subscriptionDescription(subscription)))
  }

  private var actions: some View {
    HStack(spacing: LiveSpace.tight) {
      if let login {
        LiveTwitchFollowButton(model: follow, login: login, isWordOnly: isSingleLine, onLink: onLink)
      }
      LiveTwitchWatchMoreMenu(
        video: video, dependencies: dependencies, title: isSingleLine ? title : nil, offersQueue: offersQueue,
        onStartOver: startOver
      )
    }
    .fixedSize()
  }

  private var startOver: (() -> Void)? {
    guard let archive = controller.stream?.twitchMedia?.live?.archive else { return nil }
    return { onRewind(archive, 0) }
  }

  private var login: String? {
    if let owner = video.twitchOwnerLogin { return owner }
    guard case let .channel(login) = video.twitchLink else { return nil }
    return login
  }

  private func subscriptionDescription(_ subscription: LiveTwitchSubscription) -> String {
    ([LiveTwitchChatText.subscription(subscription)] + LiveTwitchChatText.subscriptionDetails(subscription))
      .joined(separator: ", ")
  }
}
