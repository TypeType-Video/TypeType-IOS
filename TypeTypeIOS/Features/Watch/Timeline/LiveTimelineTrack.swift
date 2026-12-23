import SwiftUI

// One stroke per chapter, so that a glance tells how the video is made.
struct LiveTimelineTrack: View, Animatable {
  var position: TimeInterval
  let duration: TimeInterval
  let starts: [TimeInterval]
  let windows: [LiveSponsorBlockWindow]
  let tint: Color
  var height: CGFloat

  // The played part grows with the thumb when it jumps to the finger.
  var animatableData: AnimatablePair<CGFloat, TimeInterval> {
    get { AnimatablePair(height, position) }
    set { (height, position) = (newValue.first, newValue.second) }
  }

  var body: some View {
    Canvas { context, size in
      let played = size.width * LiveTimelineMath.fraction(of: position, in: duration)
      let line = CGRect(x: 0, y: (size.height - height) / 2, width: size.width, height: height)
      for stroke in LiveTimelineMath.strokes(starts: starts, duration: duration, width: size.width) {
        let rect = CGRect(x: stroke.lowerBound, y: line.minY, width: stroke.upperBound - stroke.lowerBound, height: height)
        let path = Path(roundedRect: rect, cornerRadius: height / 2, style: .continuous)
        context.fill(path, with: .color(tint.opacity(0.26)))
        guard played > rect.minX else { continue }
        var filled = context
        filled.clip(to: Path(CGRect(x: 0, y: line.minY, width: played, height: height)))
        filled.fill(path, with: .color(tint))
      }
      for window in windows {
        let from = size.width * LiveTimelineMath.fraction(of: window.start, in: duration)
        let to = size.width * LiveTimelineMath.fraction(of: window.end, in: duration)
        let band = CGRect(x: from, y: line.minY, width: max(to - from, 3), height: height)
        context.fill(
          Path(roundedRect: band, cornerRadius: height / 2, style: .continuous),
          with: .color(LiveSponsorBlockPalette.color(for: window.segment.category).opacity(0.34))
        )
      }
    }
  }
}

enum LiveTimelineMath {
  static let gap: CGFloat = 3

  static func fraction(of position: TimeInterval, in duration: TimeInterval) -> CGFloat {
    guard duration > 0 else { return 0 }
    return CGFloat(min(max(position / duration, 0), 1))
  }

  static func position(at x: CGFloat, width: CGFloat, duration: TimeInterval) -> TimeInterval {
    guard width > 0, duration > 0 else { return 0 }
    return duration * TimeInterval(min(max(x / width, 0), 1))
  }

  // In degrees, for a finger speed in points per second.
  static func lean(velocity: CGFloat) -> Double {
    Double(min(max(velocity / 60, -16), 16))
  }

  // Chapters too short to be seen join the one before them.
  static func strokes(starts: [TimeInterval], duration: TimeInterval, width: CGFloat) -> [ClosedRange<CGFloat>] {
    guard width > 0 else { return [] }
    var edges: [CGFloat] = [0]
    for start in starts.sorted() {
      let x = width * fraction(of: start, in: duration)
      if let last = edges.last, x - last >= gap * 3, width - x >= gap * 3 { edges.append(x) }
    }
    return edges.indices.map { index in
      let end = index + 1 < edges.count ? edges[index + 1] - gap : width
      return edges[index]...max(end, edges[index])
    }
  }
}
