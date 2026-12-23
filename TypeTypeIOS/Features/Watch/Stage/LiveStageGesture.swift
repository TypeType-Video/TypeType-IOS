import UIKit
import UIKit.UIGestureRecognizerSubclass

// One pan drives the three sizes. It sits above the page, so a scroll view already at its top hands the finger over
// instead of stretching.
@MainActor
final class LiveStageGesture: NSObject, UIGestureRecognizerDelegate {
  enum Track {
    case dock
    case lights
    case pull
    case drop
    case scenes
  }

  let stage: LivePlayerStage
  weak var coordinator: LivePlaybackCoordinator?
  private var track: Track?
  private var start = LiveStagePose()
  private weak var recognizer: LiveStagePan?

  init(stage: LivePlayerStage) {
    self.stage = stage
  }

  func attach(to view: UIView) {
    guard recognizer?.view !== view else { return }
    detach()
    let pan = LiveStagePan(target: self, action: #selector(moved(_:)))
    pan.maximumNumberOfTouches = 1
    pan.delegate = self
    view.addGestureRecognizer(pan)
    recognizer = pan
  }

  func detach() {
    if let recognizer { recognizer.view?.removeGestureRecognizer(recognizer) }
    recognizer = nil
  }

  @objc private func moved(_ pan: UIPanGestureRecognizer) {
    guard let track, let coordinator else { return }
    let travel = pan.translation(in: pan.view).y
    let speed = pan.velocity(in: pan.view).y
    switch pan.state {
    case .began, .changed:
      update(track, travel: travel)
    case .ended:
      finish(track, travel: travel, speed: speed, coordinator: coordinator)
      self.track = nil
    case .cancelled, .failed:
      finish(track, travel: 0, speed: 0, coordinator: coordinator)
      self.track = nil
    default:
      break
    }
  }

  private func update(_ track: Track, travel: CGFloat) {
    switch track {
    case .dock: stage.follow { $0.dock = (start.dock + travel / stage.geometry.dockTravel).unit }
    case .lights: stage.follow { $0.lights = (start.lights - travel / LiveStageRules.lightsTravel).unit }
    case .pull: stage.follow { $0.pull = (travel / LiveStageRules.pullTravel).unit }
    case .drop: stage.drag(bar: travel)
    case .scenes: if abs(travel) > LiveStageRules.scenesTravel { stage.scrub?.showScenes(false) }
    }
  }

  private func finish(_ track: Track, travel: CGFloat, speed: CGFloat, coordinator: LivePlaybackCoordinator) {
    let reduced = UIAccessibility.isReduceMotionEnabled
    switch track {
    case .dock:
      let length = stage.geometry.dockTravel
      let docks = LiveStageRules.lands(at: stage.pose.dock, velocity: speed / length)
      stage.settle(docked: docks, velocity: LiveStageRules.springVelocity(speed / length, from: stage.pose.dock, to: docks ? 1 : 0), reduced: reduced)
      docks ? coordinator.minimize() : coordinator.expand()
    case .lights:
      let enters = LiveStageRules.lands(at: stage.pose.lights, velocity: -speed / LiveStageRules.lightsTravel)
      stage.dim(enters, reduced: reduced)
      if enters { coordinator.controller?.enterNativeFullscreen("swipe-up") }
    case .pull:
      let leaves = LiveStageRules.lands(at: stage.pose.pull, velocity: speed / LiveStageRules.pullTravel)
      if leaves { coordinator.controller?.exitNativeFullscreen("swipe-down", byUser: true) } else { stage.dim(true, reduced: reduced) }
    case .drop:
      if travel > 36 || speed > 700 { coordinator.close() } else { stage.release(reduced: reduced) }
    case .scenes:
      if abs(speed) > 300 { stage.scrub?.showScenes(false) }
    }
  }

  func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
    guard let coordinator, coordinator.hasActivePlayback, coordinator.presentation != .hidden, !coordinator.isSetAside else { return false }
    guard coordinator.presentation == .mini else { return !(touch.view is UISlider) }
    return stage.geometry.bar.insetBy(dx: 0, dy: -LiveSpace.tight).contains(touch.location(in: gestureRecognizer.view))
  }

  func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
    guard let pan = gestureRecognizer as? LiveStagePan, let view = pan.view, let controller = coordinator?.controller
    else { return false }
    let moved = pan.translation(in: view)
    let location = pan.location(in: view)
    guard !PlayerFullscreenExitRules.belongsToSpeedRamp(
      heldFor: pan.heldFor,
      speedRampEnabled: controller.appPreferences.preferences.playerLongPressSpeedEnabled
        && stage.geometry.video(stage.pose).contains(location)
    ) else { return false }
    track = LiveStageRules.track(
      from: CGPoint(x: location.x - moved.x, y: location.y - moved.y),
      moved: moved,
      geometry: stage.geometry,
      isMini: coordinator?.presentation == .mini,
      growsToFullscreen: controller.drawsOwnPlayer,
      contentIsAtTop: Self.isAtTop(view.hitTest(location, with: nil), within: view),
      showsScenes: stage.scrub?.showsScenes == true
    )
    start = stage.shown
    return track != nil
  }

  func gestureRecognizer(
    _ gestureRecognizer: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer
  ) -> Bool {
    other is UIPanGestureRecognizer && other.view is UIScrollView
  }

  // SwiftUI already holds the touch for its taps and holds: exclusive, this pan would never start over the picture.
  func gestureRecognizer(
    _ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
  ) -> Bool {
    !(other.view is UIScrollView)
  }

  private static func isAtTop(_ touched: UIView?, within root: UIView) -> Bool {
    var current = touched
    while let view = current, view !== root {
      if let scroll = view as? UIScrollView, scroll.isScrollEnabled,
        scroll.contentSize.height > scroll.bounds.height || scroll.alwaysBounceVertical,
        scroll.contentOffset.y > -scroll.adjustedContentInset.top + 1 {
        return false
      }
      current = view.superview
    }
    return true
  }
}

// Counts from the touches themselves: read on the clock, a late frame would pass for a finger that stayed still.
private final class LiveStagePan: UIPanGestureRecognizer {
  private(set) var heldFor: TimeInterval = 0
  private var down: TimeInterval = 0

  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
    down = touches.first?.timestamp ?? event.timestamp
    heldFor = 0
    super.touchesBegan(touches, with: event)
  }

  override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
    heldFor = (touches.first?.timestamp ?? event.timestamp) - down
    super.touchesMoved(touches, with: event)
  }
}
