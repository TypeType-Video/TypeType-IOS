import SwiftUI

extension LivePlayerView {
  func handleDoubleTap(
    at location: CGPoint,
    width: CGFloat
  ) {
    LivePlayerView.logGesture("doubleTap x=\(Int(location.x))")
    guard
      !accessibleControls,
      !controller.isLiveStream,
      preferences.preferences.playerDoubleTapSeekEnabled
    else {
      return
    }
    // The middle band holds the transport buttons.
    guard location.x < width * 0.35 || location.x > width * 0.65 else {
      return
    }
    guard let direction = PlayerDoubleTapSeek.direction(
      x: location.x,
      width: width
    ) else {
      return
    }
    // Build on the last target: the reported position lags behind a seek that is still loading.
    let pending = doubleTapSeek.flatMap {
      $0.direction == direction && Date().timeIntervalSince($0.at) < 1.5 ? $0 : nil
    }
    let step = preferences.preferences.playerDoubleTapSeekSeconds
    guard let target = PlayerDoubleTapSeek.target(
      current: pending?.target ?? controller.position,
      duration: controller.duration,
      direction: direction,
      seconds: step
    ) else {
      return
    }
    let seconds = (pending?.seconds ?? 0) + step
    doubleTapSeek = (target, seconds, direction, Date())
    seekFeedback = PlayerDoubleTapSeekFeedback(
      direction: direction,
      seconds: seconds
    )
    controller.seek(to: target)
  }

  func handleSwipeAdjustment(
    _ event: PlayerSwipeAdjustmentEvent
  ) {
    if case let .began(kind, _) = event {
      LivePlayerView.logGesture("swipe began \(kind)")
    }
    guard !accessibleControls, preferences.preferences.playerSwipeBrightnessVolumeEnabled else {
      return
    }
    switch event {
    case let .began(kind, fraction):
      if kind == .brightness {
        systemBrightnessBeforeSwipe = UIScreen.main.brightness
      }
      swipeAdjustment = PlayerSwipeAdjustmentState(
        kind: kind,
        fraction: fraction
      )
    case let .updated(kind, fraction):
      swipeAdjustment = PlayerSwipeAdjustmentState(
        kind: kind,
        fraction: fraction
      )
      applySwipeAdjustment(kind: kind, fraction: fraction)
    case .ended:
      swipeAdjustment = nil
    }
  }

  func handleHorizontalSeek(
    _ event: PlayerHorizontalSeekEvent
  ) {
    guard !controller.isLiveStream else { return }
    switch event {
    case let .began(position):
      scrub.move(to: position)
    case let .updated(position, isFine):
      scrub.move(to: position, isFine: isFine)
    case let .ended(position):
      scrub.end()
      controller.seek(to: position)
    }
  }

  func applySwipeAdjustment(
    kind: PlayerSwipeAdjustmentKind,
    fraction: CGFloat
  ) {
    switch kind {
    case .brightness:
      UIScreen.main.brightness = fraction
    case .volume:
      systemVolume.set(fraction)
    }
  }

  func restoreSystemBrightness() {
    if let brightness = systemBrightnessBeforeSwipe {
      UIScreen.main.brightness = brightness
      systemBrightnessBeforeSwipe = nil
    }
  }
}
