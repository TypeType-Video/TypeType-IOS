import SwiftUI

struct LiveVideoThumbnail: View {
  let video: LiveVideoItem
  let url: URL?
  var progress: Double?
  var isCurrent = false
  var showsDuration = true
  var cornerRadius = LiveRadius.thumbnail

  var body: some View {
    Color.clear
      .aspectRatio(16 / 9, contentMode: .fit)
      .overlay { LiveRemoteImage(url: url) }
      .overlay {
        if isCurrent {
          Color.black.opacity(0.45)
          Image(systemName: "speaker.wave.2.fill").foregroundStyle(.white)
        }
      }
      .overlay(alignment: .topLeading) { state.padding(6) }
      .overlay(alignment: .bottomTrailing) { duration.padding(6) }
      .liveThumbnailProgress(progress)
      .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
      .livePlayerAnchor(video.url)
  }

  @ViewBuilder private var duration: some View {
    if showsDuration, !video.isLive, video.duration > 0 {
      LiveThumbnailBadge(text: Text(LiveVideoMetadataFormatter.duration(video.duration)))
    }
  }

  @ViewBuilder private var state: some View {
    HStack(spacing: LiveSpace.hair) {
      if video.isLive {
        LiveThumbnailBadge(text: Text("LIVE"), color: .red)
      } else if video.isPostLive {
        LiveThumbnailBadge(text: Text("STREAMED"))
      }
      if video.requiresMembership { LiveThumbnailBadge(text: Text("MEMBERS")) }
    }
  }
}

struct LiveThumbnailBadge: View {
  let text: Text
  var color = Color.black.opacity(0.78)

  var body: some View {
    text
      .font(.footnote.weight(.semibold))
      .monospacedDigit()
      .foregroundStyle(.white)
      .dynamicTypeSize(...DynamicTypeSize.xxLarge)
      .padding(.horizontal, 6)
      .padding(.vertical, 2)
      .background(color, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
  }
}
