import SwiftUI

struct LiveChannelHeaderView: View {
  let channel: LiveChannelPage
  @ObservedObject var viewModel: LiveChannelViewModel
  @Environment(\.themePalette) private var palette
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  var body: some View {
    let layout = dynamicTypeSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: LiveSpace.small))
      : AnyLayout(HStackLayout(alignment: .center, spacing: LiveSpace.small))
    VStack(alignment: .leading, spacing: LiveSpace.regular) {
      layout {
        LiveRemoteImage(url: channel.avatar)
          .frame(width: 72, height: 72)
          .clipShape(Circle())
          .overlay { Circle().strokeBorder(.white.opacity(0.12), lineWidth: 1) }
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 2) {
          HStack(spacing: LiveSpace.hair) {
            Text(channel.name)
              .liveText(.section)
              .lineLimit(2)
              .accessibilityAddTraits(.isHeader)
            if channel.isVerified {
              Image(systemName: "checkmark.seal.fill")
                .liveText(.detail)
                .foregroundStyle(.secondary)
                .accessibilityLabel("Verified")
            }
          }
          Text(LiveVideoMetadataFormatter.subscribers(channel.subscriberCount))
            .liveText(.text)
            .foregroundStyle(.secondary)
        }
      }
      subscription
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  @ViewBuilder private var subscription: some View {
    Group {
      if viewModel.isSubscribed {
        Menu {
          if viewModel.isNotificationsAvailable {
            Button(
              viewModel.isNotificationsEnabled ? "Turn off notifications" : "Turn on notifications",
              systemImage: viewModel.isNotificationsEnabled ? "bell.slash" : "bell"
            ) { Task { await viewModel.toggleNotifications() } }
              .disabled(viewModel.isChangingNotifications)
          }
          Button("Unsubscribe", systemImage: "person.badge.minus", role: .destructive, action: toggle)
        } label: {
          label("Subscribed", icon: viewModel.isNotificationsEnabled ? "bell.fill" : "checkmark")
            .foregroundStyle(Color.primary)
            .background(palette.groupedSurface, in: Capsule())
        }
        .accessibilityHint(Text("Shows notification and unsubscribe options"))
      } else {
        Button(action: toggle) {
          label("Subscribe", icon: "plus")
            .foregroundStyle(palette.onAccent)
            .background(palette.accent, in: Capsule())
        }
        .buttonStyle(.plain)
      }
    }
    .frame(maxWidth: 420)
    .overlay { if viewModel.isChangingSubscription { ProgressView() } }
    .disabled(viewModel.isChangingSubscription)
    .liveMotion(.quick, value: viewModel.isSubscribed)
    .accessibilityIdentifier("live.channel.subscription")
  }

  private func label(_ title: LocalizedStringKey, icon: String) -> some View {
    Label(title, systemImage: icon)
      .liveText(.strong)
      .opacity(viewModel.isChangingSubscription ? 0 : 1)
      .frame(maxWidth: .infinity, minHeight: LiveTarget.minimum)
      .contentShape(Capsule())
  }

  private func toggle() {
    Task { await viewModel.toggleSubscription() }
  }
}
