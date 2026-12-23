import SwiftUI

struct LiveTwitchWatchInfos: View {
  @ObservedObject var controller: LivePlayerController
  let video: LiveVideoItem
  let dependencies: AppDependencies

  var body: some View {
    VStack(alignment: .leading, spacing: LiveSpace.regular) {
      if controller.stream?.isLive == true, let tags = controller.stream?.twitchMedia?.live?.tags, !tags.isEmpty {
        Text(verbatim: tags.joined(separator: " · "))
          .liveText(.detail).fontWeight(.semibold)
          .foregroundStyle(.secondary)
          .lineLimit(2)
      }
      LivePlaybackQueueView(coordinator: dependencies.playbackCoordinator, deArrowStore: dependencies.deArrowStore)
    }
    .padding(LiveSpace.regular)
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}
