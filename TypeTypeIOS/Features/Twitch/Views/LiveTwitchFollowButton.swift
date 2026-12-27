import SwiftUI

// One line, never wrapped: the row around it gives way, not the label.
struct LiveTwitchFollowButton: View {
  @ObservedObject var model: LiveTwitchFollowModel
  let login: String
  var isWordOnly = false
  var onLink: (() -> Void)?
  @Environment(\.liveTwitchAccount) private var account
  @Environment(\.themePalette) private var palette

  var body: some View {
    if let account {
      Group {
        if model.needsRelink {
          link("Link again", systemImage: "exclamationmark.triangle.fill", tint: .orange)
            .accessibilityHint(Text("Twitch no longer accepts the linked account. Link it again in Linked accounts."))
        } else if model.linked == false {
          link("Follow", systemImage: "heart", tint: palette.accent)
            .accessibilityHint(Text("Link a Twitch account to follow channels."))
        } else if let state = model.state {
          Button { Task { await model.toggle(login: login, account: account) } } label: {
            Label(state.following ? "Following" : "Follow", systemImage: state.following ? "heart.fill" : "heart")
          }
          .modifier(LiveTwitchFollowLook(following: state.following, accent: palette.accent))
          .disabled(model.pending)
          .accessibilityLabel(state.following ? Text("Unfollow") : Text("Follow"))
          .accessibilityAddTraits(state.following ? .isSelected : [])
        } else if model.lookupFailed {
          Button { Task { await model.load(login: login, account: account) } } label: {
            Label("Retry", systemImage: "arrow.clockwise")
          }
          .buttonStyle(.bordered)
          .disabled(model.checking)
          .accessibilityLabel(Text("Follow state unknown"))
          .accessibilityHint(Text("Checks again whether you follow this channel."))
        } else if model.checking {
          Button {} label: { ProgressView() }
            .buttonStyle(.bordered)
            .disabled(true)
            .accessibilityLabel(Text("Checking whether you follow this channel"))
        }
      }
      .labelStyle(LiveTwitchFollowLabel(isWordOnly: isWordOnly))
      .controlSize(.small)
      .lineLimit(1)
      .fixedSize()
      .accessibilityIdentifier("live.twitch.follow")
    }
  }

  @ViewBuilder
  private func link(_ title: LocalizedStringKey, systemImage: String, tint: Color) -> some View {
    Group {
      if let onLink {
        Button(action: onLink) { Label(title, systemImage: systemImage) }
      } else {
        NavigationLink(value: LiveTwitchRoute.linkAccount) { Label(title, systemImage: systemImage) }
      }
    }
    .buttonStyle(.borderedProminent)
    .tint(tint)
  }
}

private struct LiveTwitchFollowLabel: LabelStyle {
  let isWordOnly: Bool

  func makeBody(configuration: Configuration) -> some View {
    HStack(spacing: LiveSpace.hair) {
      if !isWordOnly { configuration.icon }
      configuration.title
    }
  }
}

// Once done, following is a quiet fact, no longer the thing to press.
private struct LiveTwitchFollowLook: ViewModifier {
  let following: Bool
  let accent: Color

  func body(content: Content) -> some View {
    if following {
      content.buttonStyle(.bordered).tint(.primary)
    } else {
      content.buttonStyle(.borderedProminent).tint(accent)
    }
  }
}

struct LiveTwitchFollowRow: View {
  let login: String
  @ObservedObject var model: LiveTwitchFollowModel
  @ObservedObject var alerts: LiveTwitchLiveAlertsModel
  @Environment(\.liveTwitchAccount) private var account

  var body: some View {
    VStack(alignment: .leading, spacing: LiveSpace.tight) {
      HStack(spacing: LiveSpace.tight) {
        LiveTwitchFollowButton(model: model, login: login)
        if model.state?.following == true, let account, let current = alerts.alerts, current.enabled {
          LiveTwitchLiveBell(notifies: current.notifies(login)) {
            Task { await alerts.set(login, notifies: !current.notifies(login), account: account) }
          }
        }
        if let subscription = model.subscription { LiveTwitchSubBadge(subscription: subscription) }
      }
      if model.failed {
        Text("Twitch refused the follow.").liveText(.detail).foregroundStyle(.red)
      }
    }
    .task(id: model.state?.following) {
      // The bell needs its own lookup when the first one failed along with the follow state.
      if model.state?.following == true, alerts.alerts == nil, let account { await alerts.load(account) }
    }
  }
}

struct LiveTwitchLiveBell: View {
  let notifies: Bool
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      Image(systemName: notifies ? "bell.fill" : "bell.slash")
    }
    .buttonStyle(.bordered)
    .controlSize(.small)
    .tint(notifies ? .primary : .secondary)
    .fixedSize()
    .accessibilityLabel(notifies ? Text("Live notifications on") : Text("Live notifications off"))
    .accessibilityHint(notifies ? Text("Stops the notifications when this channel goes live.")
                                : Text("Sends a notification when this channel goes live."))
    .accessibilityIdentifier("live.twitch.live-bell")
  }
}

struct LiveTwitchSubBadge: View {
  let subscription: LiveTwitchSubscription

  var body: some View {
    Label { Text(verbatim: LiveTwitchChatText.subscription(subscription)) } icon: { Image(systemName: "star.fill") }
      .liveText(.detail)
      .foregroundStyle(.secondary)
      .lineLimit(1)
      .fixedSize()
      .padding(.horizontal, LiveSpace.small)
      .padding(.vertical, LiveSpace.hair)
      .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: LiveRadius.thumbnail))
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(Text(verbatim: ([LiveTwitchChatText.subscription(subscription)] + LiveTwitchChatText.subscriptionDetails(subscription)).joined(separator: ", ")))
  }
}
