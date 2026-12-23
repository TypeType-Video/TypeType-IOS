import SwiftUI

// Where the player is between its three sizes. Views that must not redraw at every frame hold it without observing.
@MainActor
final class LivePlayerStage: ObservableObject {
  @Published private(set) var pose = LiveStagePose(dock: 1)
  @Published private(set) var origin: CGRect?
  // Sideways or downward travel of a bar being thrown away.
  @Published private(set) var drop: CGFloat = 0
  // With motion reduced nothing travels: the player fades in where it belongs.
  @Published private(set) var veil: CGFloat = 1
  let chrome = LiveStageChrome()
  weak var scrub: LiveScrub?
  var geometry = LiveStageGeometry()
  // The pose on screen, spring included: a finger that lands mid-flight starts from there.
  var shown = LiveStagePose(dock: 1)

  func open(from card: CGRect?, reduced: Bool) {
    var transaction = Transaction()
    transaction.disablesAnimations = true
    withTransaction(transaction) {
      origin = card
      drop = 0
      pose = LiveStagePose(flight: 0)
    }
    chrome.isQuiet = true
    guard !reduced else { return fade { $0.flight = 1 } }
    move(.ample) { $0.flight = 1 }
  }

  func settle(docked: Bool, velocity: CGFloat = 0, reduced: Bool) {
    let target: CGFloat = docked ? 1 : 0
    if docked, shown.dock < 1 { chrome.docks = true }
    chrome.isQuiet = true
    let land: (inout LiveStagePose) -> Void = {
      $0.dock = target
      $0.flight = 1
      $0.lights = 0
    }
    reduced ? fade(land) : move(docked ? .natural : .ample, velocity: velocity, land)
  }

  // A page that closes without docking takes its shade over the app with it.
  func leave(reduced: Bool) {
    guard pose.dock < 1 else { return }
    guard !reduced else { return withAnimation(LiveMotion.natural.animation(reduced: true)) { veil = 0 } }
    move(.natural) {
      $0.flight = 0
      $0.lights = 0
    }
  }

  func dim(_ dimmed: Bool, reduced: Bool) {
    move(.ample, reduced: reduced) {
      $0.lights = dimmed ? 1 : 0
      $0.pull = 0
    }
  }

  func release(reduced: Bool) {
    move(.natural, reduced: reduced) {
      $0.lights = 0
      $0.pull = 0
    }
    withAnimation(LiveMotion.natural.animation(reduced: reduced)) { drop = 0 }
  }

  func follow(_ change: (inout LiveStagePose) -> Void) {
    chrome.isQuiet = true
    var transaction = Transaction()
    transaction.isContinuous = true
    withTransaction(transaction) { change(&pose) }
  }

  func drag(bar distance: CGFloat) {
    drop = max(distance, 0)
  }

  private func move(
    _ motion: LiveMotion, velocity: CGFloat = 0, reduced: Bool = false,
    _ change: @escaping (inout LiveStagePose) -> Void
  ) {
    withAnimation(motion.animation(reduced: reduced, velocity: velocity), completionCriteria: .logicallyComplete) {
      change(&pose)
      veil = 1
    } completion: { [weak self] in
      self?.rest()
    }
  }

  private func fade(_ change: (inout LiveStagePose) -> Void) {
    var transaction = Transaction()
    transaction.disablesAnimations = true
    withTransaction(transaction) {
      change(&pose)
      veil = 0
    }
    withAnimation(LiveMotion.natural.animation(reduced: true), completionCriteria: .logicallyComplete) {
      veil = 1
    } completion: { [weak self] in
      self?.rest()
    }
  }

  private func rest() {
    chrome.isQuiet = false
    guard chrome.docks, pose.dock == 1 else { return }
    chrome.docks = false
    LiveHaptics.docked.play()
  }
}

// Kept apart from the pose: it changes twice per gesture, not at every frame.
@MainActor
final class LiveStageChrome: ObservableObject {
  @Published var isQuiet = false
  @Published var fillsScreen = false
  var docks = false
}
