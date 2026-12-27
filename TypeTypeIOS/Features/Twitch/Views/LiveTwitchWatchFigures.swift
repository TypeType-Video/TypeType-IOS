import SwiftUI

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
      Text(verbatim: Self.sentence(live: controller.stream?.twitchMedia?.live, now: now) ?? views)
        .lineLimit(2)
    }
    .liveText(.detail)
    .monospacedDigit()
    .foregroundStyle(.secondary)
  }

  private var views: String {
    if case .channel = video.twitchLink { return "" }
    let views = controller.stream?.viewCount ?? video.viewCount
    return views > 0 ? String(localized: "\(LiveTwitchFormat.count(Int(views))) views") : ""
  }

  static func sentence(live: LiveTwitchStream?, now: Date) -> String? {
    guard let live else { return nil }
    var parts = [String(localized: "\(LiveTwitchFormat.count(live.viewers)) watching")]
    if let elapsed = LiveTwitchFormat.elapsed(since: live.startedAt, now: now) {
      parts.append(String(localized: "Live for \(elapsed)"))
    }
    if let game = live.game?.name { parts.append(game) }
    return parts.joined(separator: " · ")
  }

  // The same figures bare, for a single line; VoiceOver keeps the sentence.
  static func bare(live: LiveTwitchStream, now: Date) -> String {
    [LiveTwitchFormat.count(live.viewers), LiveTwitchFormat.shortElapsed(since: live.startedAt, now: now)]
      .compactMap { $0 }
      .joined(separator: " · ")
  }
}
