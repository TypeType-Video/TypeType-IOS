import SwiftUI

// For a video that has no small pictures: its time as a ruler that rises under the finger.
struct LiveTimeRuler: View, Animatable {
  let duration: TimeInterval
  let starts: [TimeInterval]
  let width: CGFloat
  let height: CGFloat
  var position: TimeInterval

  private static let pitch: CGFloat = 6
  private static let reach: CGFloat = 54

  var animatableData: TimeInterval {
    get { position }
    set { position = newValue }
  }

  var body: some View {
    Canvas { context, size in
      let head = size.width * LiveTimelineMath.fraction(of: position, in: duration)
      let marks = starts.filter { $0 > 0 }.map { size.width * LiveTimelineMath.fraction(of: $0, in: duration) }
      let count = Int(size.width / Self.pitch)
      for index in 0...max(count, 1) {
        let x = min(CGFloat(index) * Self.pitch, size.width - 1)
        let near = max(1 - abs(x - head) / Self.reach, 0)
        let isMark = marks.contains { abs($0 - x) <= Self.pitch / 2 }
        let rest: CGFloat = isMark ? 0.5 : 0.22
        let tall = size.height * (rest + (1 - rest) * near * near)
        let stroke = CGRect(x: x - 1, y: size.height - tall, width: 2, height: tall)
        context.fill(
          Path(roundedRect: stroke, cornerRadius: 1),
          with: .color(.white.opacity(x <= head ? 1 : isMark ? 0.6 : 0.34))
        )
      }
    }
    .frame(width: width, height: height)
  }
}
