import AVFoundation
import SwiftUI

// Keeps the picture of the card on the player until the video shows its own: no black in between.
struct LivePosterCover: View {
  let url: URL
  @ObservedObject var controller: LivePlayerController
  @State private var isLifted = false

  var body: some View {
    ZStack {
      if !isLifted { LiveRemoteImage(url: url).transition(.opacity) }
    }
    .accessibilityHidden(true)
    .task(id: controller.extrasReleased) {
      guard controller.extrasReleased else {
        isLifted = false
        return
      }
      await firstPicture()
      guard !Task.isCancelled else { return }
      withAnimation(LiveMotion.quick.current) { isLifted = true }
    }
  }

  // The player says it is ready a few frames before the first one is drawn.
  private func firstPicture() async {
    let step = Duration.milliseconds(16)
    for _ in 0..<60 {
      guard !Task.isCancelled, let layer = controller.nativePlayback?.player.videoLayer, !controller.audioOnly else { return }
      if #available(iOS 17.4, *), layer.isReadyForDisplay { return }
      try? await Task.sleep(for: step)
    }
  }
}
