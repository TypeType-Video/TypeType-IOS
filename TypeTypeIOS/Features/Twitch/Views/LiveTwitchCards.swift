import SwiftUI

// The video card again, for a live: large leads, row fills, small stands in a shelf.
struct LiveTwitchStreamCard: View {
  let stream: LiveTwitchStream
  var format = LiveVideoCard.Format.large
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  var body: some View {
    layout {
      LiveTwitchThumbnail(url: stream.previewURL) {
        LiveTwitchOnAir(stream: stream, showsDuration: format == .large)
      } trailing: {
        EmptyView()
      }
      .livePlayerAnchor(LiveTwitchPlayback.item(live: stream).url)
      .frame(width: isBeside ? LiveVideoCardMetrics.rowPicture : nil)
      HStack(alignment: .top, spacing: LiveSpace.small) {
        if format == .large { LiveTwitchAvatar(url: stream.user.avatarURL, size: LiveVideoCardMetrics.avatar) }
        VStack(alignment: .leading, spacing: 2) {
          Text(verbatim: stream.title)
            .liveText(format == .large ? .title : .strong)
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? 4 : 2)
            .multilineTextAlignment(.leading)
            .padding(.bottom, 2)
          Group {
            Text(verbatim: stream.user.name)
            if let game = stream.game { Text(verbatim: game.name) }
          }
          .liveText(.detail)
          .foregroundStyle(.secondary)
          .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
      }
    }
    .contentShape(Rectangle())
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text("\(stream.user.name) live: \(stream.title)"))
    .accessibilityValue(Text("\(LiveTwitchFormat.count(stream.viewers)) watching"))
    .accessibilityHint(Text("Plays the live."))
    .accessibilityIdentifier("live.twitch.stream.\(stream.user.login)")
  }

  private var isBeside: Bool { format == .row && !dynamicTypeSize.isAccessibilitySize }

  private var layout: AnyLayout {
    isBeside
      ? AnyLayout(HStackLayout(alignment: .top, spacing: LiveSpace.small))
      : AnyLayout(VStackLayout(alignment: .leading, spacing: format == .large ? LiveSpace.small : LiveSpace.tight))
  }
}

struct LiveTwitchGameCard: View {
  let game: LiveTwitchGame

  var body: some View {
    VStack(alignment: .leading, spacing: LiveSpace.tight) {
      LiveRemoteImage(url: LiveImageURLResolver.resolve(game.boxArtURL), contentMode: .fill)
        .frame(width: 112, height: 150)
        .clipShape(RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous))
      Text(verbatim: game.name)
        .liveText(.strong)
        .lineLimit(2, reservesSpace: true)
      if let viewers = game.viewers {
        Text("\(LiveTwitchFormat.count(viewers)) watching")
          .liveText(.detail)
          .foregroundStyle(.secondary)
      }
    }
    .frame(width: 112, alignment: .leading)
    .contentShape(Rectangle())
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text(verbatim: game.name))
    .accessibilityHint(Text("Shows the lives in this category."))
  }
}

struct LiveTwitchVideoCard: View {
  let title: String
  let previewURL: String
  let duration: Int
  let detail: String
  var isLarge = false
  let action: (() -> Void)?

  var body: some View {
    if let action {
      Button(action: action) { content }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: title))
        .accessibilityValue(Text(verbatim: detail))
    } else {
      content
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: title))
        .accessibilityValue(Text(verbatim: detail))
    }
  }

  private var content: some View {
    layout {
      LiveTwitchThumbnail(url: previewURL) {
        EmptyView()
      } trailing: {
        if duration > 0 {
          LiveThumbnailBadge(text: Text(verbatim: LiveVideoMetadataFormatter.duration(Int64(duration))))
        }
      }
      .frame(width: isLarge ? nil : LiveVideoCardMetrics.rowPicture)
      VStack(alignment: .leading, spacing: LiveSpace.hair) {
        Text(verbatim: title)
          .liveText(isLarge ? .title : .strong)
          .lineLimit(2)
          .multilineTextAlignment(.leading)
        Text(verbatim: detail)
          .liveText(.detail)
          .foregroundStyle(.secondary)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .contentShape(Rectangle())
  }

  private var layout: AnyLayout {
    isLarge
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: LiveSpace.small))
      : AnyLayout(HStackLayout(alignment: .top, spacing: LiveSpace.small))
  }
}

struct LiveTwitchThumbnail<Leading: View, Trailing: View>: View {
  let url: String
  var progress: Double?
  @ViewBuilder let leading: () -> Leading
  @ViewBuilder let trailing: () -> Trailing

  var body: some View {
    LiveRemoteImage(url: LiveImageURLResolver.resolve(url), contentMode: .fill)
      .aspectRatio(16 / 9, contentMode: .fit)
      .liveThumbnailProgress(progress)
      .clipShape(RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous))
      .overlay(alignment: .topLeading) { leading().padding(LiveSpace.tight) }
      .overlay(alignment: .bottomTrailing) { trailing().padding(LiveSpace.tight) }
  }
}

struct LiveTwitchAvatar: View {
  let url: String
  let size: CGFloat

  var body: some View {
    LiveRemoteImage(url: LiveImageURLResolver.resolve(url), contentMode: .fill)
      .frame(width: size, height: size)
      .clipShape(Circle())
      .accessibilityHidden(true)
  }
}
