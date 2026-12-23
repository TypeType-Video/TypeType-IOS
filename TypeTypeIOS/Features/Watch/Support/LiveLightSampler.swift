import AVFoundation
import UIKit

struct LiveLightColor: Equatable, Sendable {
  var red: Double
  var green: Double
  var blue: Double

  var uiColor: UIColor { UIColor(red: red, green: green, blue: blue, alpha: 1) }

  func distance(to other: Self) -> Double {
    abs(red - other.red) + abs(green - other.green) + abs(blue - other.blue)
  }
}

// The colours along the bottom of a picture, from a few hundred of its points. A vivid point counts for more than a dull
// one: a plain mean of grass, sky and fur is a grey that belongs to none of them.
enum LiveLightSampler {
  static let zones = 3

  static func colors(of buffer: CVPixelBuffer) -> [LiveLightColor]? {
    guard CVPixelBufferLockBaseAddress(buffer, .readOnly) == kCVReturnSuccess else { return nil }
    defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
    guard CVPixelBufferGetPlaneCount(buffer) == 2 else { return nil }
    let format = CVPixelBufferGetPixelFormatType(buffer)
    let depth: Int
    switch format {
    case kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange: depth = 1
    case kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange, kCVPixelFormatType_420YpCbCr10BiPlanarFullRange: depth = 2
    default: return nil
    }
    guard let luma = CVPixelBufferGetBaseAddressOfPlane(buffer, 0), let chroma = CVPixelBufferGetBaseAddressOfPlane(buffer, 1)
    else { return nil }
    let lumaRow = CVPixelBufferGetBytesPerRowOfPlane(buffer, 0), chromaRow = CVPixelBufferGetBytesPerRowOfPlane(buffer, 1)
    let width = CVPixelBufferGetWidthOfPlane(buffer, 1), height = CVPixelBufferGetHeightOfPlane(buffer, 1)
    guard width >= zones * 4, height >= 8 else { return nil }
    // Ten-bit samples keep their value in the high bits: the upper byte is enough here.
    let high = depth - 1
    return (0..<zones).map { zone in
      var mean = LiveLightMean()
      for row in 0..<8 {
        let line = height * 45 / 100 + row * (height * 50 / 100) / 8
        for column in 0..<16 {
          let x = (zone * 16 + column) * width / (zones * 16)
          mean.add(rgb(
            y: Double(luma.load(fromByteOffset: line * 2 * lumaRow + x * 2 * depth + high, as: UInt8.self)),
            cb: Double(chroma.load(fromByteOffset: line * chromaRow + x * 2 * depth + high, as: UInt8.self)),
            cr: Double(chroma.load(fromByteOffset: line * chromaRow + (x * 2 + 1) * depth + high, as: UInt8.self))
          ))
        }
      }
      return mean.color
    }
  }

  static func colors(of image: CGImage) -> [LiveLightColor]? {
    let columns = zones * 8, rows = 16
    var pixels = [UInt8](repeating: 0, count: columns * rows * 4)
    guard let context = CGContext(
      data: &pixels, width: columns, height: rows, bitsPerComponent: 8, bytesPerRow: columns * 4,
      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    ) else { return nil }
    context.interpolationQuality = .medium
    context.draw(image, in: CGRect(x: 0, y: 0, width: columns, height: rows))
    return (0..<zones).map { zone in
      var mean = LiveLightMean()
      for row in (rows / 2)..<rows {
        for column in 0..<8 {
          let at = (row * columns + zone * 8 + column) * 4
          mean.add(LiveLightColor(
            red: Double(pixels[at]) / 255, green: Double(pixels[at + 1]) / 255, blue: Double(pixels[at + 2]) / 255
          ))
        }
      }
      return mean.color
    }
  }

  // BT.709, video range. The light only needs the hue, so a full-range picture may be a shade off.
  static func rgb(y: Double, cb: Double, cr: Double) -> LiveLightColor {
    let luma = 1.164 * (y - 16), blue = cb - 128, red = cr - 128
    func unit(_ value: Double) -> Double { min(max(value / 255, 0), 1) }
    return LiveLightColor(
      red: unit(luma + 1.793 * red), green: unit(luma - 0.213 * blue - 0.533 * red), blue: unit(luma + 2.112 * blue)
    )
  }
}

struct LiveLightMean {
  private var red = 0.0
  private var green = 0.0
  private var blue = 0.0
  private var total = 0.0

  mutating func add(_ color: LiveLightColor) {
    let spread = max(color.red, color.green, color.blue) - min(color.red, color.green, color.blue)
    let weight = 0.02 + spread * spread
    red += color.red * weight
    green += color.green * weight
    blue += color.blue * weight
    total += weight
  }

  var color: LiveLightColor {
    guard total > 0 else { return LiveLightColor(red: 0, green: 0, blue: 0) }
    return LiveLightColor(red: red / total, green: green / total, blue: blue / total)
  }
}
