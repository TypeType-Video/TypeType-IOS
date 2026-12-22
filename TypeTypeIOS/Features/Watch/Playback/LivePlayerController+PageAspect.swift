import CoreGraphics

extension LivePlayerController {
  // The shape of the picture on the watch page. 16:9 until the stream is known and for audio only; clamped so a
  // vertical or very wide stream does not take the page or shrink to a strip.
  var pageAspectRatio: CGFloat {
    LivePlayerPageAspect.ratio(width: audioOnly ? 0 : preparation?.video?.width ?? 0, height: preparation?.video?.height ?? 0)
  }
}

enum LivePlayerPageAspect {
  static let standard: CGFloat = 16 / 9
  static let range: ClosedRange<CGFloat> = (4 / 3)...2.4

  static func ratio(width: Int, height: Int) -> CGFloat {
    guard width > 0, height > 0 else { return standard }
    let ratio = CGFloat(width) / CGFloat(height)
    return min(max(ratio, range.lowerBound), range.upperBound)
  }

  // A taller frame than 16:9 on an iPad leaves no room for the page.
  static func fitted(_ ratio: CGFloat, wide: Bool) -> CGFloat {
    wide ? max(ratio, standard) : ratio
  }
}
