import CoreGraphics

enum LiveStageRules {
  static let lightsTravel: CGFloat = 200
  static let pullTravel: CGFloat = 260
  static let timelineBand: CGFloat = 44
  static let scenesTravel: CGFloat = 24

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
    contentIsAtTop: Bool,
    showsScenes: Bool = false
  ) -> LiveStageGesture.Track? {
    guard abs(moved.y) > abs(moved.x) else { return nil }
    let down = moved.y > 0
    if isMini { return down ? .drop : .dock }
    if showsScenes, putsScenesAway(from: start, down: down, geometry: geometry) { return .scenes }
    if geometry.isFullscreen {
      let picture = geometry.fullscreenVideo
      guard !showsScenes, picture.contains(start) else { return nil }
      return down && PlayerFullscreenExitRules.canBegin(startLocation: CGPoint(x: start.x - picture.minX, y: start.y), size: picture.size, translation: CGSize(width: moved.x, height: moved.y))
        ? .pull : nil
    }
    let video = geometry.pageVideo
    // The timeline lies right under the picture: a finger there is looking for a moment.
    if geometry.hasTimeline, start.x <= video.maxX, start.y > video.maxY, start.y < video.maxY + timelineBand { return nil }
    if video.contains(start) || start.y < video.minY {
      return down ? .dock : growsToFullscreen ? .lights : nil
    }
    return down && contentIsAtTop ? .dock : nil
  }

  // The chapters go back where they came from: down in full screen, up to the bar on the page.
  private static func putsScenesAway(from start: CGPoint, down: Bool, geometry: LiveStageGeometry) -> Bool {
    guard !geometry.isFullscreen else {
      let picture = geometry.fullscreenVideo
      let top = geometry.size.height - LiveFullscreenBar.scenesHeight - LiveTimelineCaption.height - LiveSpace.small
      let isMiddle = start.x >= picture.minX + picture.width * 0.35 && start.x <= picture.minX + picture.width * 0.65
      return down && picture.contains(start) && (start.y > top || isMiddle && start.y < top - timelineBand)
    }
    let video = geometry.pageVideo
    let top = video.maxY + timelineBand
    return !down && start.x <= video.maxX && start.y >= top && start.y < video.maxY + LiveWatchBar.height + LiveFullscreenBar.scenesHeight
  }
}
