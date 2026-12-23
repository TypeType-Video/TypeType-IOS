import SwiftUI

struct LiveTwitchLiveNow: View {
  let spotlight: LiveTwitchSpotlight
  @Environment(\.liveTwitchPlay) private var play

  var body: some View {
    if let stream = spotlight.stream {
      VStack(alignment: .leading, spacing: LiveSpace.regular) {
        Button { play(LiveTwitchPlayback.item(live: stream)) } label: { LiveTwitchPoster(stream: stream) }
          .buttonStyle(LivePressStyle(scale: 0.98))
        if !spotlight.others.isEmpty {
          ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(alignment: .top, spacing: LiveSpace.small) {
              ForEach(spotlight.others) { stream in
                Button { play(LiveTwitchPlayback.item(live: stream)) } label: {
                  LiveTwitchStreamCard(stream: stream, format: .small).frame(width: LiveVideoCardMetrics.smallCard)
                }
                .buttonStyle(.plain)
              }
            }
          }
          .scrollClipDisabled()
        }
      }
    }
  }
}
