import SwiftUI

extension LiveVideoCard {
  var texts: some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(branding.title)
        .liveText(format == .large ? .title : .strong)
        .foregroundStyle(isCurrent ? palette.accent : .primary)
        .lineLimit(dynamicTypeSize.isAccessibilitySize ? 4 : 2)
        .multilineTextAlignment(.leading)
        .padding(.bottom, 2)
      if format == .large {
        line([video.uploaderName, detail].filter { !$0.isEmpty }.joined(separator: " · "), isVerified: false)
      } else {
        if showsChannel { line(video.uploaderName, isVerified: video.uploaderVerified) }
        line(detail, isVerified: false)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  @ViewBuilder
  private func line(_ text: String, isVerified: Bool) -> some View {
    if !text.isEmpty {
      HStack(spacing: LiveSpace.hair) {
        Text(verbatim: text).lineLimit(dynamicTypeSize.isAccessibilitySize ? 3 : format == .large ? 2 : 1)
        if isVerified { Image(systemName: "checkmark.seal.fill").imageScale(.small) }
      }
      .liveText(.detail)
      .foregroundStyle(.secondary)
      .multilineTextAlignment(.leading)
    }
  }

  // Shorts from a search come without any channel: an empty circle there reads as a broken image.
  @ViewBuilder var channelAvatar: some View {
    if video.uploaderAvatar != nil || !video.uploaderURL.isEmpty {
      Button { (onChannel ?? action)() } label: {
        LiveRemoteImage(url: video.uploaderAvatar)
          .frame(width: LiveVideoCardMetrics.avatar, height: LiveVideoCardMetrics.avatar)
          .clipShape(Circle())
      }
      .buttonStyle(.plain)
      .accessibilityHidden(true)
    }
  }

  @ViewBuilder var channelAction: some View {
    if let onChannel, !video.uploaderURL.isEmpty {
      Button("Open channel \(video.uploaderName)", action: onChannel)
    }
  }

  @ViewBuilder var menuButton: some View {
    if let quickActionsMenu {
      LiveDotMenu(isPresented: $showsActions) { quickActionsMenu }
        .buttonStyle(.plain)
        .accessibilityLabel("More actions for \(branding.title)")
        .padding(.top, -10)
        .padding(.trailing, -LiveSpace.small)
        .padding(.leading, -LiveSpace.small)
    }
  }
}
