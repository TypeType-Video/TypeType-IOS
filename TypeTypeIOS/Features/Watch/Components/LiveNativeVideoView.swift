import AVFoundation
import SwiftUI

struct LiveNativeVideoView: UIViewRepresentable {
  // Shorts show the picture without its window; only the page hands it to Picture in Picture.
  enum Surface {
    case page
    case short
  }

  let playback: LiveNativePlayback
  let controller: LivePlayerController
  var surface = Surface.page
  var onSwipeAdjustment: ((PlayerSwipeAdjustmentEvent) -> Void)? = nil
  var onHorizontalSeek: ((PlayerHorizontalSeekEvent) -> Void)? = nil

  func makeCoordinator() -> LivePlayerLayerCoordinator {
    LivePlayerLayerCoordinator(controller: controller)
  }

  func makeUIView(context: Context) -> LiveNativeVideoHostView {
    let view = LiveNativeVideoHostView()
    // The page shows its own light beside an upright picture.
    view.backgroundColor = surface == .page ? .clear : .black
    // Never paint outside the host: interim frames bleed a band under the controls during the transition.
    view.clipsToBounds = true
    if onSwipeAdjustment != nil || onHorizontalSeek != nil {
      context.coordinator.surfaceGestures.install(in: view)
    }
    updateUIView(view, context: context)
    return view
  }

  func updateUIView(_ view: LiveNativeVideoHostView, context: Context) {
    playback.player.videoLayer.videoGravity = controller.imageMode.videoGravity
    if view.window != nil && view.bounds.size.width > 0 {
      view.setNeedsLayout()
    }
    view.adopt(playback.player.videoLayer)
    // Do not re-bind while landscape full screen owns the layer: a controller on a layer that changes windows gets
    // promoted to PiP.
    if surface == .page, !controller.isPresentingFullscreen {
      controller.pictureInPicture.installNativeContent(
        layer: playback.player.videoLayer,
        playback: playback.pictureInPictureSource
      )
    }
    context.coordinator.surfaceGestures.swipeHandler = onSwipeAdjustment
    context.coordinator.surfaceGestures.horizontalSeekHandler = onHorizontalSeek
  }

  static func dismantleUIView(_ view: LiveNativeVideoHostView, coordinator: LivePlayerLayerCoordinator) {
    coordinator.invalidate()
  }
}

final class LiveNativeVideoHostView: UIView {
  private weak var videoLayer: AVSampleBufferDisplayLayer?

  func adopt(_ layer: AVSampleBufferDisplayLayer) {
    videoLayer = layer
    guard layer.superlayer !== self.layer else { return }
    // No flush: it starves the picture until the next segment while audio plays on.
    layer.removeFromSuperlayer()
    self.layer.addSublayer(layer)
    place(layer, during: 0)
    setNeedsLayout()
  }

  // A layer without a view animates every change by itself: the first picture would then slide in from a corner. It
  // only moves together with a view that is being animated, or a stale band shows under the controls.
  private func place(_ layer: AVSampleBufferDisplayLayer, during duration: TimeInterval) {
    CATransaction.begin()
    CATransaction.setDisableActions(duration == 0)
    CATransaction.setAnimationDuration(duration)
    layer.frame = bounds
    CATransaction.commit()
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    guard let videoLayer, videoLayer.superlayer === layer else { return }
    place(videoLayer, during: UIView.inheritedAnimationDuration)
  }
}
