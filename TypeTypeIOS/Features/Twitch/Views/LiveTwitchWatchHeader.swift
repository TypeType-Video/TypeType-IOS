import SwiftUI

// The title and its live figures, then the channel with the follow button. The buttons keep their one-line labels and
// the channel name gives way; at accessibility text sizes the buttons move under the channel instead.
struct LiveTwitchWatchHeader: View {
  @ObservedObject var controller: LivePlayerController
  let video: LiveVideoItem
  let dependencies: AppDependencies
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
      VStack(alignment: .leading, spacing: LiveSpace.hair) {
        Text(verbatim: controller.stream?.title ?? video.title)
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
    .padding(.bottom, LiveSpace.small)
    .frame(maxWidth: .infinity, alignment: .leading)
    .task(id: "\(login ?? "")|\(linkVisits)") {
      if let login, let account { await follow.load(login: login, account: account) }
    }
  }

  private var channel: some View {
    Button(action: onChannel) {
      HStack(spacing: LiveSpace.small) {
        LiveTwitchAvatar(url: controller.stream?.uploaderAvatarURL ?? video.uploaderAvatarURL, size: 40)
        VStack(alignment: .leading, spacing: 2) {
          Text(verbatim: controller.stream?.uploaderName ?? video.uploaderName)
            .liveText(.strong)
            .lineLimit(1)
          if let subscription = follow.subscription {
            Label { Text(verbatim: LiveTwitchChatText.subscriptionLength(subscription)) } icon: { Image(systemName: "star.fill") }
              .liveText(.detail)
              .foregroundStyle(.secondary)
              .lineLimit(1)
              .accessibilityElement(children: .ignore)
              .accessibilityLabel(Text(verbatim: subscriptionDescription(subscription)))
          }
        }
      }
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityHint(Text("Opens the Twitch channel."))
    .accessibilityIdentifier("live.twitch.watch.channel")
  }

  private var actions: some View {
    HStack(spacing: LiveSpace.tight) {
      if let login {
        LiveTwitchFollowButton(model: follow, login: login, onLink: onLink)
      }
      LiveTwitchWatchMoreMenu(
        video: video, dependencies: dependencies, offersQueue: offersQueue, onStartOver: startOver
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

// Under the title: the live badge and its audience, or the views of a recording or a clip.
struct LiveTwitchWatchFigures: View {
  @ObservedObject var controller: LivePlayerController
  let video: LiveVideoItem
  let now: Date

  var body: some View {
    HStack(alignment: .firstTextBaseline, spacing: LiveSpace.tight) {
      if controller.stream?.isLive == true {
        Text("LIVE")
          .liveText(.detail).fontWeight(.semibold)
          .foregroundStyle(.white)
          .padding(.horizontal, LiveSpace.tight)
          .padding(.vertical, 2)
          .background(Color.red, in: RoundedRectangle(cornerRadius: LiveSpace.hair, style: .continuous))
          .fixedSize()
          .accessibilityLabel(Text("Live"))
      }
      Text(verbatim: parts.joined(separator: " · "))
        .lineLimit(2)
    }
    .liveText(.detail)
    .monospacedDigit()
    .foregroundStyle(.secondary)
  }

  private var parts: [String] {
    if let live = controller.stream?.twitchMedia?.live {
      var parts = [String(localized: "\(LiveTwitchFormat.count(live.viewers)) watching")]
      if let started = LiveTwitchFormat.date(live.startedAt) {
        let elapsed = Duration.seconds(now.timeIntervalSince(started))
        parts.append(String(localized: "Live for \(elapsed.formatted(.units(allowed: [.hours, .minutes], width: .narrow)))"))
      }
      if let game = live.game?.name { parts.append(game) }
      return parts
    }
    if case .channel = video.twitchLink { return [] }
    let views = controller.stream?.viewCount ?? video.viewCount
    return views > 0 ? [String(localized: "\(LiveTwitchFormat.count(Int(views))) views")] : []
  }
}
