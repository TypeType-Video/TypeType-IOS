import SwiftUI

struct LiveVideoChannelRow: View {
  let video: LiveVideoItem
  let subscriberCount: Int64?
  let onChannel: () -> Void
  @StateObject private var viewModel: LiveVideoEngagementViewModel
  @Environment(\.liveWatchExtrasEnabled) private var extrasEnabled
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  init(
    video: LiveVideoItem,
    allowsSubscription: Bool,
    service: LiveSubscriptionsServiceProtocol,
    subscriberCount: Int64?,
    onChannel: @escaping () -> Void
  ) {
    self.video = video
    self.subscriberCount = subscriberCount
    self.onChannel = onChannel
    _viewModel = StateObject(
      wrappedValue: LiveVideoEngagementViewModel(
        video: video,
        allowsSubscription: allowsSubscription,
        service: service
      )
    )
  }

  var body: some View {
    VStack(alignment: .leading, spacing: LiveSpace.tight) {
      banner
      if let message = viewModel.message {
        Text(message)
          .liveText(.detail)
          .foregroundStyle(.secondary)
          .transition(.opacity)
      }
    }
    .task(id: extrasEnabled) {
      guard extrasEnabled else { return }
      await viewModel.prepare()
    }
    .accessibilityIdentifier("live.video.engagement")
  }

  @ViewBuilder private var banner: some View {
    if dynamicTypeSize.isAccessibilitySize {
      VStack(alignment: .leading, spacing: LiveSpace.small) { channelButton; subscription(isShort: false) }
    } else {
      // The name comes first: the button gives up its word before the channel loses a letter.
      ViewThatFits(in: .horizontal) {
        HStack(spacing: LiveSpace.small) { channelButton; subscription(isShort: false) }
        HStack(spacing: LiveSpace.small) { channelButton; subscription(isShort: true) }
      }
    }
  }

  private var channelButton: some View {
    Button(action: onChannel) {
      channelIdentity
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityIdentifier("live.video.channel.banner")
  }

  private func subscription(isShort: Bool) -> some View {
    subscribeButton(isShort: isShort)
      .fixedSize()
      .opacity(viewModel.isKnown ? 1 : 0)
      .disabled(!viewModel.isKnown)
      .accessibilityHidden(!viewModel.isKnown)
      .liveMotion(.quick, value: viewModel.isKnown)
  }

  private var channelIdentity: some View {
    HStack(spacing: LiveSpace.small) {
      LiveRemoteImage(url: video.uploaderAvatar)
        .frame(width: 40, height: 40)
        .clipShape(Circle())
      VStack(alignment: .leading, spacing: 2) {
        HStack(spacing: LiveSpace.hair) {
          if video.uploaderName.isEmpty {
            TypeTypeSkeleton(cornerRadius: 5).frame(width: 140, height: 16)
          } else {
            Text(video.uploaderName)
              .liveText(.title)
              .foregroundStyle(.primary)
              .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
              .fixedSize(horizontal: false, vertical: true)
          }
          if video.uploaderVerified {
            Image(systemName: "checkmark.seal.fill")
              .liveText(.detail)
              .foregroundStyle(.blue)
              .accessibilityLabel("Verified")
          }
        }
        if let subscriberCount, subscriberCount > 0 {
          Text(LiveVideoMetadataFormatter.subscribers(subscriberCount))
            .liveText(.detail)
            .foregroundStyle(.secondary)
            .accessibilityIdentifier("live.video.channel.subscribers")
        }
      }
    }
  }

  @ViewBuilder
  private func subscribeButton(isShort: Bool) -> some View {
    if viewModel.canSubscribe {
      if viewModel.isChanging {
        ProgressView()
          .controlSize(.small)
          .frame(width: 44, height: 44)
      } else if viewModel.isSubscribed {
        Menu {
          Button("Unsubscribe", systemImage: "person.badge.minus", role: .destructive) {
            Task { await viewModel.toggleSubscription() }
          }
        } label: {
          HStack(spacing: LiveSpace.hair) {
            Image(systemName: "checkmark")
            if !isShort { Text("Subscribed") }
          }
          .liveText(.strong)
          .foregroundStyle(Color.secondary)
          .frame(minWidth: LiveTarget.minimum, minHeight: LiveTarget.minimum, alignment: .trailing)
          .contentShape(Rectangle())
        }
        .tint(.secondary)
        .disabled(viewModel.isLoading)
        .accessibilityLabel(Text("Subscribed"))
        .accessibilityIdentifier("live.video.subscribe")
      } else {
        Button("Subscribe") {
          Task { await viewModel.toggleSubscription() }
        }
        .buttonStyle(LiveChipButtonStyle(isFilled: true, minHeight: 36))
        .disabled(viewModel.isLoading)
        .accessibilityIdentifier("live.video.subscribe")
      }
    }
  }
}
