import SwiftUI

struct LivePictureInPictureNotice: View {
  @ObservedObject var pictureInPicture: LivePictureInPictureDriver

  var body: some View {
    if pictureInPicture.isEngaged {
      ZStack {
        Color.black
        VStack(spacing: LiveSpace.small) {
          Image(systemName: "pip")
            .font(.system(size: 34, weight: .medium))
            .foregroundStyle(.white)
          Text("Playing in Picture in Picture")
            .liveText(.title)
            .foregroundStyle(.white)
          Button("Show in Player") {
            pictureInPicture.bringInline()
          }
          .liveProminentButton()
          .accessibilityIdentifier("live.player.pip.bringInline")
        }
        .padding(LiveSpace.wide)
      }
      .accessibilityIdentifier("live.player.pip.notice")
    }
  }
}
