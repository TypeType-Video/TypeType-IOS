import CoreGraphics

struct LiveStagePose: Equatable {
  // 0 on the page, 1 in the bar above the tabs.
  var dock: CGFloat = 0
  // 0 on the touched card, 1 in place.
  var flight: CGFloat = 1
  // 0 with the page lit, 1 with only the picture left.
  var lights: CGFloat = 0
  // How far full screen is being pulled down.
  var pull: CGFloat = 0
}

// Where the page lies, and the part of it the sheet lets through, in the measures of the page itself.
struct LiveStagePageFrame: Equatable {
  let scale: CGFloat
  let origin: CGPoint
  let window: CGRect
}

// Every size of the player and the way between them, from numbers alone.
struct LiveStageGeometry: Equatable {
  var size: CGSize = .zero
  var top: CGFloat = 0
  var bottom: CGFloat = 0
  var side: CGFloat = 0
  // What the tab bar covers, measured from the bottom of the screen.
  var tabBar: CGFloat = 0
  var aspectRatio: CGFloat = 16 / 9
  var sideColumn: CGFloat = 0
  var inset: CGFloat = 0
  var isWide = false
  var isFullscreen = false
  // What a chat beside the picture takes from a full screen.
  var sideChat: CGFloat = 0
  // The camera only takes room on its own side, while the system leaves the same on both.
  var cameraLeads = false
  var hasTimeline = true
  var origin: CGRect?

  static let barHeight: CGFloat = 64
  static let barInset: CGFloat = 8
  static let cornerWidth: CGFloat = 340
  static let cornerCaption: CGFloat = 64

  var screen: CGRect { CGRect(origin: .zero, size: size) }

  var pageVideo: CGRect {
    let width = max(size.width - sideColumn - inset * 2, 1)
    return CGRect(x: inset, y: top, width: width, height: width / aspectRatio)
  }

  var fullscreenVideo: CGRect {
    guard sideChat > 0 else { return screen }
    let lead = cameraLeads ? side : 0
    return CGRect(x: lead, y: 0, width: max(size.width - lead - sideChat, 1), height: size.height)
  }

  var bar: CGRect {
    guard isWide else {
      return CGRect(
        x: Self.barInset, y: size.height - tabBar - Self.barHeight - Self.barInset,
        width: max(size.width - Self.barInset * 2, 1), height: Self.barHeight
      )
    }
    let height = Self.cornerWidth / aspectRatio + Self.cornerCaption
    return CGRect(
      x: size.width - Self.cornerWidth - 20, y: size.height - max(tabBar, 20) - height,
      width: Self.cornerWidth, height: height
    )
  }

  var barVideo: CGRect {
    guard isWide else {
      let height = bar.height - Self.barInset * 2
      return CGRect(x: bar.minX + Self.barInset, y: bar.minY + Self.barInset, width: height * 16 / 9, height: height)
    }
    return CGRect(x: bar.minX, y: bar.minY, width: bar.width, height: bar.width / aspectRatio)
  }

  // The finger moves the sheet by exactly its own travel.
  var dockTravel: CGFloat { max(bar.minY, 1) }

  func sheet(_ pose: LiveStagePose) -> CGRect {
    let dock = pose.dock.unit
    var rect = screen.mixed(with: bar, shrinking(dock))
    rect.origin.y = bar.minY * dock
    rect.size.height = size.height + (bar.height - size.height) * dock
    return departure.mixed(with: rect, pose.flight.unit)
  }

  func video(_ pose: LiveStagePose) -> CGRect {
    if isFullscreen {
      let full = fullscreenVideo
      let scale = 1 - 0.18 * pose.pull.unit
      let shrunk = CGSize(width: full.width * scale, height: full.height * scale)
      return CGRect(
        x: full.midX - shrunk.width / 2, y: full.midY - shrunk.height / 2 + 60 * pose.pull.unit,
        width: shrunk.width, height: shrunk.height
      )
    }
    let dock = pose.dock.unit
    let docked = fitted(in: barVideo)
    var rect = pageVideo.mixed(with: docked, shrinking(dock))
    let from = bar.minY * dock + pageVideo.minY * (1 - dock)
    rect.origin.y = from + (docked.minY - bar.minY) * dock
    rect = originVideo.mixed(with: rect, pose.flight.unit)
    return raised(rect, by: pose.lights.unit)
  }

  // Everything under the picture is laid out once, for the page, and follows the picture as one piece.
  func page(_ pose: LiveStagePose) -> LiveStagePageFrame {
    guard !isFullscreen else { return LiveStagePageFrame(scale: 1, origin: .zero, window: screen) }
    let picture = video(LiveStagePose(dock: pose.dock, flight: pose.flight))
    let scale = max(picture.width / max(pageVideo.width, 1), 0.01)
    let origin = CGPoint(x: picture.minX - pageVideo.minX * scale, y: picture.minY - pageVideo.minY * scale)
    let sheet = sheet(pose)
    return LiveStagePageFrame(
      scale: scale, origin: origin,
      window: CGRect(
        x: (sheet.minX - origin.x) / scale, y: (sheet.minY - origin.y) / scale,
        width: sheet.width / scale, height: sheet.height / scale
      )
    )
  }

  func corner(_ pose: LiveStagePose) -> CGFloat {
    let rounded = (pose.dock.unit / 0.08).unit * (LiveRadius.sheet + (LiveRadius.card - LiveRadius.sheet) * pose.dock.unit)
    return LiveRadius.thumbnail * (1 - pose.flight.unit) + rounded * pose.flight.unit
  }

  func videoCorner(_ pose: LiveStagePose) -> CGFloat {
    if isFullscreen { return LiveRadius.sheet * pose.pull.unit }
    let page = inset > 0 ? LiveRadius.card : 0
    let docked = isWide ? LiveRadius.card : LiveRadius.inside(LiveRadius.card, inset: Self.barInset)
    let resting = page + (docked - page) * pose.dock.unit
    return LiveRadius.thumbnail * (1 - pose.flight.unit) + resting * pose.flight.unit
  }

  // The sheet narrows at the pace of the picture, or an empty band opens beside it.
  private func shrinking(_ dock: CGFloat) -> CGFloat {
    dock.ramp(from: 0.46, to: 0.92)
  }

  private var departure: CGRect {
    origin ?? CGRect(x: 0, y: size.height, width: size.width, height: size.height)
  }

  private var originVideo: CGRect {
    guard let origin else { return pageVideo.offsetBy(dx: 0, dy: size.height) }
    return fitted(in: origin)
  }

  // Only the width leads: the picture keeps its own shape at every size.
  private func fitted(in rect: CGRect) -> CGRect {
    let width = min(rect.width, rect.height * aspectRatio)
    let height = width / aspectRatio
    return CGRect(x: rect.midX - width / 2, y: rect.midY - height / 2, width: width, height: height)
  }

  private func raised(_ rect: CGRect, by lights: CGFloat) -> CGRect {
    guard lights > 0 else { return rect }
    let grown = rect.insetBy(dx: -rect.width * 0.05 * lights, dy: -rect.height * 0.05 * lights)
    return grown.offsetBy(dx: 0, dy: (size.height / 2 - rect.midY) * 0.3 * lights)
  }
}

extension CGFloat {
  var unit: CGFloat { Swift.min(Swift.max(self, 0), 1) }

  func ramp(from start: CGFloat, to end: CGFloat) -> CGFloat {
    ((self - start) / (end - start)).unit
  }
}

extension CGRect {
  func mixed(with other: CGRect, _ amount: CGFloat) -> CGRect {
    CGRect(
      x: minX + (other.minX - minX) * amount, y: minY + (other.minY - minY) * amount,
      width: width + (other.width - width) * amount, height: height + (other.height - height) * amount
    )
  }
}
