import CoreGraphics
import Foundation

// What one finger does on the timeline: a tap goes there, a slide follows it, a slide with the finger well above the bar
// is finer, and a swipe that only crosses the bar changes nothing.
struct LiveTimelineGrip: Equatable {
  enum Phase: Equatable {
    case touched
    case held
    case refused
  }

  static let fineRate: Double = 0.25
  static let fineDistance: CGFloat = 70

  private(set) var phase = Phase.touched
  private(set) var isFine = false
  private var anchor: CGFloat = 0
  private var origin: TimeInterval = 0
  private var target: TimeInterval = 0

  // Nil once the finger has shown that it was only passing.
  mutating func move(
    to location: CGPoint, translation: CGSize, width: CGFloat, height: CGFloat, duration: TimeInterval
  ) -> TimeInterval? {
    if phase == .touched {
      if abs(translation.width) > 10 {
        phase = .held
      } else if abs(translation.height) > 14 {
        phase = .refused
      }
    }
    guard phase != .refused else { return nil }
    let fine = phase == .held && max(-location.y, location.y - height) > Self.fineDistance
    if fine != isFine {
      isFine = fine
      anchor = location.x
      origin = target
    }
    if isFine {
      let moved = TimeInterval((location.x - anchor) / max(width, 1)) * duration * Self.fineRate
      target = min(max(origin + moved, 0), duration)
    } else {
      target = LiveTimelineMath.position(at: location.x, width: width, duration: duration)
    }
    return target
  }
}
