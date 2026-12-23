import Foundation

extension LiveLightColor {
  // Any picture must light the room well: its hue is kept, its strength is not. A nearly grey picture gives a plain
  // grey light, since the little colour it holds would turn muddy once spread over a page.
  func roomTone(isDark: Bool) -> LiveLightColor {
    let high = max(red, green, blue), low = min(red, green, blue)
    let strength = high > 0 ? (high - low) / high : 0
    let vivid = min(max((strength - 0.14) / 0.26, 0), 1) * min(high / 0.12, 1)
    let saturation = vivid * (isDark ? 0.62 : 0.2)
    let brightness = isDark ? 0.2 + 0.22 * vivid : 0.93
    return Self(hue: hue(high: high, low: low), saturation: saturation, brightness: brightness)
  }

  private func hue(high: Double, low: Double) -> Double {
    let span = high - low
    guard span > 0 else { return 0 }
    let sector: Double
    if high == red { sector = (green - blue) / span } else if high == green { sector = 2 + (blue - red) / span } else { sector = 4 + (red - green) / span }
    return (sector / 6 + 1).truncatingRemainder(dividingBy: 1)
  }

  private init(hue: Double, saturation: Double, brightness: Double) {
    func channel(_ offset: Double) -> Double {
      let k = (offset + hue * 6).truncatingRemainder(dividingBy: 6)
      return brightness - brightness * saturation * max(0, min(k, 4 - k, 1))
    }
    self.init(red: channel(5), green: channel(3), blue: channel(1))
  }
}
