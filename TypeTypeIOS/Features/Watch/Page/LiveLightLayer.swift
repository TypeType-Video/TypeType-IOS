import SwiftUI

// Core Animation blends the colours by itself: the app does nothing between two readings.
struct LiveLightLayer: UIViewRepresentable {
  typealias Stop = (place: CGFloat, strength: CGFloat)
  let colors: [UIColor]
  let fall: [Stop]

  func makeUIView(context: Context) -> LightView { LightView() }

  func updateUIView(_ view: LightView, context: Context) {
    view.falloff.locations = fall.map { NSNumber(value: Double($0.place)) }
    view.falloff.colors = fall.map { UIColor.black.withAlphaComponent($0.strength).cgColor }
    view.show(colors.map(\.cgColor))
  }

  final class LightView: UIView {
    override class var layerClass: AnyClass { CAGradientLayer.self }
    let falloff = CAGradientLayer()

    override init(frame: CGRect) {
      super.init(frame: frame)
      isUserInteractionEnabled = false
      layer.mask = falloff
      if let gradient = layer as? CAGradientLayer {
        gradient.startPoint = CGPoint(x: 0, y: 0.5)
        gradient.endPoint = CGPoint(x: 1, y: 0.5)
      }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() {
      super.layoutSubviews()
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      falloff.frame = bounds
      CATransaction.commit()
    }

    func show(_ colors: [CGColor]) {
      guard let gradient = layer as? CAGradientLayer, !colors.isEmpty, (gradient.colors as? [CGColor]) != colors else { return }
      let clear = colors.map { $0.copy(alpha: 0) ?? $0 }
      let shown = gradient.presentation()?.colors ?? gradient.colors ?? clear
      let blend = CABasicAnimation(keyPath: "colors")
      blend.fromValue = shown.count == colors.count ? shown : clear
      blend.toValue = colors
      blend.duration = 1.6
      blend.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
      gradient.colors = colors
      gradient.add(blend, forKey: "light")
    }
  }
}
