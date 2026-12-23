import SwiftUI

struct LiveNotificationRow: View {
  let notification: LiveNotification
  @ObservedObject private var deArrowStore: LiveDeArrowStore
  let onOpen: () -> Void
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  init(
    notification: LiveNotification,
    deArrowStore: LiveDeArrowStore,
    onOpen: @escaping () -> Void
  ) {
    self.notification = notification
    self.deArrowStore = deArrowStore
    self.onOpen = onOpen
  }

  private var isStacked: Bool { dynamicTypeSize.isAccessibilitySize }

  var body: some View {
    let layout = isStacked
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: LiveSpace.tight))
      : AnyLayout(HStackLayout(alignment: .top, spacing: LiveSpace.small))
    Button(action: onOpen) {
      layout {
        thumbnail
          .frame(width: LiveVideoCardMetrics.rowPicture, height: LiveVideoCardMetrics.rowPicture * 9 / 16)
          .clipShape(RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous))
        VStack(alignment: .leading, spacing: 2) {
          Text(verbatim: notification.live == nil ? branding.title : kindLabel)
            .liveText(.strong)
            .lineLimit(isStacked ? nil : 2)
            .multilineTextAlignment(.leading)
            .padding(.bottom, 2)
          Group {
            Text(verbatim: subject).lineLimit(isStacked ? 3 : 1)
            Text(dateLine)
          }
          .liveText(.detail)
          .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        if !isStacked { unreadDot }
      }
      .overlay(alignment: .topTrailing) { if isStacked { unreadDot } }
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityIdentifier("live.notifications.row")
    .accessibilityValue(notification.read ? Text("Read") : Text("Unread"))
    .task { await deArrowStore.prepare(notification.video) }
  }

  private var unreadDot: some View {
    Circle()
      .fill(.tint)
      .frame(width: 8, height: 8)
      .padding(.top, LiveSpace.tight)
      .opacity(notification.read ? 0 : 1)
      .accessibilityHidden(true)
  }

  private var subject: String {
    guard let live = notification.live else { return notification.channelName }
    return live.category.isEmpty ? branding.title : live.category
  }

  private var date: Date {
    let value = notification.publishedAt > 10_000_000_000
      ? TimeInterval(notification.publishedAt) / 1_000
      : TimeInterval(notification.publishedAt)
    return Date(timeIntervalSince1970: value)
  }

  private var kindLabel: String {
    if notification.live != nil { return String(localized: "\(notification.channelName) is live") }
    return notification.type == "subscription_new_video" ? String(localized: "New video") : notification.title
  }

  @ViewBuilder
  private var thumbnail: some View {
    if notification.live != nil {
      ZStack {
        Color.primary.opacity(0.08)
        LiveRemoteImage(url: URL(string: notification.channelAvatarURL))
          .frame(width: 44, height: 44)
          .clipShape(Circle())
          .overlay { Circle().stroke(Color.red, lineWidth: 2) }
      }
    } else {
      LiveRemoteImage(url: branding.thumbnailURL)
        .aspectRatio(16 / 9, contentMode: .fill)
    }
  }

  private var dateLine: String {
    guard date > Date().addingTimeInterval(60) else {
      return date.formatted(.relative(presentation: .named))
    }
    return String(localized: "Scheduled \(date.formatted(date: .abbreviated, time: .shortened))")
  }

  private var branding: LiveVideoBranding {
    deArrowStore.branding(for: notification.video)
  }
}
