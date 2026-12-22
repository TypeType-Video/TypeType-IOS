import CoreImage.CIFilterBuiltins
import UIKit

// The whole glow in one tiny picture: a live blur on the page would be computed again with every frame of the video.
enum LiveAmbientGlow {
  static let size = CGSize(width: 64, height: 60)

  static func render(_ poster: UIImage) async -> UIImage? {
    await Task.detached(priority: .utility) { draw(poster) }.value
  }

  static func draw(_ poster: UIImage) -> UIImage? {
    guard let poster = poster.cgImage, let small = context(), let faded = context() else { return nil }
    let frame = CGRect(origin: .zero, size: size)
    let scale = max(size.width / CGFloat(poster.width), size.height / CGFloat(poster.height))
    let filled = CGSize(width: CGFloat(poster.width) * scale, height: CGFloat(poster.height) * scale)
    small.interpolationQuality = .high
    small.draw(
      poster,
      in: CGRect(x: (size.width - filled.width) / 2, y: (size.height - filled.height) / 2, width: filled.width, height: filled.height)
    )
    guard let picture = small.makeImage(), let blurred = blur(picture, in: frame) else { return nil }
    faded.draw(blurred, in: frame)
    fade(faded)
    return faded.makeImage().map { UIImage(cgImage: $0) }
  }

  private static func blur(_ picture: CGImage, in frame: CGRect) -> CGImage? {
    let saturation = CIFilter.colorControls()
    saturation.inputImage = CIImage(cgImage: picture)
    saturation.saturation = 1.3
    let blur = CIFilter.gaussianBlur()
    blur.inputImage = saturation.outputImage
    blur.radius = Float(frame.width * 0.15)
    guard let output = blur.outputImage else { return nil }
    return CIContext(options: [.workingColorSpace: NSNull()]).createCGImage(output, from: frame)
  }

  private static func fade(_ context: CGContext) {
    let colors = [UIColor.black.cgColor, UIColor.black.cgColor, UIColor.clear.cgColor] as CFArray
    guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.45, 1]) else { return }
    context.setBlendMode(.destinationIn)
    context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: size.height), end: .zero, options: [])
  }

  private static func context() -> CGContext? {
    CGContext(
      data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0,
      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )
  }
}
