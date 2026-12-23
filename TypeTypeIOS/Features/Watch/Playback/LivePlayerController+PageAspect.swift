import CoreGraphics

extension LivePlayerController {
  // The shape of the picture on the watch page. 16:9 until the stream is known and for audio only; clamped so a
  // vertical or very wide stream does not take the page or shrink to a strip.
  var pageAspectRatio: CGFloat {
    LivePlayerPageAspect.ratio(width: audioOnly ? 0 : preparation?.video?.width ?? 0, height: preparation?.video?.height ?? 0)
  }

  // An upright picture is narrower than the frame it is given.
  var leavesSidesEmpty: Bool {
    guard !audioOnly, let video = preparation?.video, video.width > 0, video.height > 0 else { return false }
    return CGFloat(video.width) / CGFloat(video.height) < LivePlayerPageAspect.range.lowerBound
  }
}

enum LivePlayerPageAspect {
  static let standard: CGFloat = 16 / 9
  // An upright video gets a square: larger, the page under it would be out of sight.
  static let range: ClosedRange<CGFloat> = 1...2.4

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
