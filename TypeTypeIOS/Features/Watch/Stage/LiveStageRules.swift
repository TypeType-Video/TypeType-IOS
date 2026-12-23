import CoreGraphics

enum LiveStageRules {
  static let lightsTravel: CGFloat = 200
  static let pullTravel: CGFloat = 260
  static let timelineBand: CGFloat = 44

  // A flick decides by its speed, a slow drag by where it stops.
  static func lands(at position: CGFloat, velocity: CGFloat) -> Bool {
    if abs(velocity) > 0.9 { return velocity > 0 }
    return position + velocity * 0.2 > 0.38
  }

  static func springVelocity(_ velocity: CGFloat, from: CGFloat, to: CGFloat) -> CGFloat {
    let left = to - from
    guard abs(left) > 0.02 else { return 0 }
    return min(max(velocity / left, -4), 12)
  }

  static func track(
    from start: CGPoint,
    moved: CGPoint,
    geometry: LiveStageGeometry,
    isMini: Bool,
    growsToFullscreen: Bool,
    contentIsAtTop: Bool
  ) -> LiveStageGesture.Track? {
    guard abs(moved.y) > abs(moved.x) else { return nil }
    let down = moved.y > 0
    if isMini { return down ? .drop : .dock }
    if geometry.isFullscreen {
      return down && PlayerFullscreenExitRules.canBegin(startLocation: start, size: geometry.size, translation: CGSize(width: moved.x, height: moved.y))
        ? .pull : nil
    }
    let video = geometry.pageVideo
    // The timeline lies right under the picture: a finger there is looking for a moment.
    if start.x <= video.maxX, start.y > video.maxY, start.y < video.maxY + timelineBand { return nil }
    if video.contains(start) || start.y < video.minY {
      return down ? .dock : growsToFullscreen ? .lights : nil
    }
    return down && contentIsAtTop ? .dock : nil
  }
}
