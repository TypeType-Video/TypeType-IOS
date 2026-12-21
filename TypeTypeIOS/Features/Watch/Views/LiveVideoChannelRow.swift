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
    VStack(alignment: .leading, spacing: 8) {
      banner
      if let message = viewModel.message {
        Text(message)
          .font(.caption)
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

  private var banner: some View {
    let layout = dynamicTypeSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
      : AnyLayout(HStackLayout(spacing: 12))
    return layout {
      Button(action: onChannel) {
        channelIdentity
          .frame(maxWidth: .infinity, alignment: .leading)
          .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityIdentifier("live.video.channel.banner")
      subscribeButton
        .fixedSize()
    }
  }

  private var channelIdentity: some View {
    HStack(spacing: 12) {
      LiveRemoteImage(url: video.uploaderAvatar)
        .frame(width: 44, height: 44)
        .clipShape(Circle())
      VStack(alignment: .leading, spacing: 2) {
        HStack(spacing: 4) {
          if video.uploaderName.isEmpty {
            TypeTypeSkeleton(cornerRadius: 5).frame(width: 140, height: 16)
          } else {
            Text(video.uploaderName)
              .font(.headline)
              .foregroundStyle(.primary)
              .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
          }
          if video.uploaderVerified {
            Image(systemName: "checkmark.seal.fill")
              .font(.caption)
              .foregroundStyle(.blue)
              .accessibilityLabel("Verified")
          }
        }
        if let subscriberCount, subscriberCount > 0 {
          Text(LiveVideoMetadataFormatter.subscribers(subscriberCount))
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .accessibilityIdentifier("live.video.channel.subscribers")
        }
      }
    }
  }

  @ViewBuilder private var subscribeButton: some View {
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
          LiveActionCapsule(systemImage: "checkmark", title: "Subscribed")
        }
        .disabled(viewModel.isLoading)
        .accessibilityLabel(Text("Subscribed"))
        .accessibilityIdentifier("live.video.subscribe")
      } else {
        Button("Subscribe") {
          Task { await viewModel.toggleSubscription() }
        }
        // Solid primary: the one strong button on the page, set apart from the grey action chips.
        .buttonStyle(LiveChipButtonStyle(isFilled: true, isActive: false, minHeight: 44))
        .disabled(viewModel.isLoading)
        .accessibilityIdentifier("live.video.subscribe")
      }
    }
  }
}
