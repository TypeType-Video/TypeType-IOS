import SwiftUI

// The little television at the size of a fingertip: a light body, a red screen. Held, its aerials open and its screen
// lights up.
struct TypeTypeSeekbarGlyph: View, Animatable {
  var tint: Color = .white
  // From 0 at rest to 1 in the hand.
  var hold: CGFloat = 0

  private static let red = Color(red: 0xEF / 255, green: 0x44 / 255, blue: 0x44 / 255)

  var animatableData: CGFloat {
    get { hold }
    set { hold = newValue }
  }

  var body: some View {
    Canvas { context, size in
      let scale = min(size.width, size.height) / 64
      context.translateBy(x: (size.width - 64 * scale) / 2, y: (size.height - 64 * scale) / 2)
      context.scaleBy(x: scale, y: scale)
      let open = 9 + 6 * hold
      var aerials = Path()
      aerials.move(to: CGPoint(x: 32 - open, y: 5 + 2 * hold))
      aerials.addLine(to: CGPoint(x: 32, y: 18))
      aerials.addLine(to: CGPoint(x: 32 + open, y: 5 + 2 * hold))
      context.stroke(aerials, with: .color(tint), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
      context.fill(Path(roundedRect: CGRect(x: 4, y: 16, width: 56, height: 43), cornerRadius: LiveRadius.thumbnail), with: .color(tint))
      let screen = Path(roundedRect: CGRect(x: 10, y: 22, width: 44, height: 31), cornerRadius: 7)
      context.fill(screen, with: .color(Self.red))
      guard hold > 0 else { return }
      var lit = context
      lit.clip(to: screen)
      lit.fill(
        Path(CGRect(x: 10, y: 22, width: 44, height: 31)),
        with: .radialGradient(
          Gradient(colors: [.white.opacity(0.85 * hold), .white.opacity(0)]),
          center: CGPoint(x: 26, y: 32), startRadius: 0, endRadius: 24
        )
      )
    }
    .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
  }
}
