import SwiftUI

extension LiveStagePose: Animatable {
  var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>> {
    get { AnimatablePair(AnimatablePair(dock, flight), AnimatablePair(lights, pull)) }
    set {
      dock = newValue.first.first
      flight = newValue.first.second
      lights = newValue.second.first
      pull = newValue.second.second
    }
  }
}

// One part of the stage, placed again at every step of the spring instead of straight between its two ends.
protocol LiveStagePart: ViewModifier, Animatable {
  var pose: LiveStagePose { get set }
}

extension LiveStagePart {
  var animatableData: LiveStagePose.AnimatableData {
    get { pose.animatableData }
    set { pose.animatableData = newValue }
  }
}

struct LiveStageVideoPlacement: LiveStagePart {
  var pose: LiveStagePose
  let geometry: LiveStageGeometry
  let stage: LivePlayerStage

  var animatableData: LiveStagePose.AnimatableData {
    get { pose.animatableData }
    set {
      pose.animatableData = newValue
      stage.shown = pose
    }
  }

  func body(content: Content) -> some View {
    let base = geometry.isFullscreen ? geometry.fullscreenVideo : geometry.pageVideo
    let rect = geometry.video(pose)
    let scale = max(rect.width / max(base.width, 1), 0.01)
    content
      .frame(width: base.width, height: base.height)
      .clipShape(RoundedRectangle(cornerRadius: geometry.videoCorner(pose) / scale, style: .continuous))
      .scaleEffect(scale, anchor: .topLeading)
      .offset(x: rect.minX, y: rect.minY)
  }
}

struct LiveStageSheetPlacement: LiveStagePart {
  var pose: LiveStagePose
  let geometry: LiveStageGeometry

  func body(content: Content) -> some View {
    let sheet = geometry.sheet(pose)
    let page = geometry.page(pose)
    // The light falls from the picture at every size, and still fills the sheet when the picture is alone in a corner.
    ZStack(alignment: .topLeading) {
      LiveThemeBackground()
      content
        .frame(width: geometry.size.width, height: geometry.size.height)
        .scaleEffect(x: sheet.width / max(geometry.size.width, 1), y: page.scale, anchor: .topLeading)
        .offset(x: sheet.minX, y: page.origin.y)
    }
    .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
    .clipShape(LiveStageWindow(rect: sheet, corner: geometry.corner(pose)))
    .opacity(Double(1 - pose.dock.ramp(from: 0.9, to: 1)))
  }
}

struct LiveStagePagePlacement: LiveStagePart {
  var pose: LiveStagePose
  let geometry: LiveStageGeometry

  func body(content: Content) -> some View {
    let lit = 1 - pose.lights.ramp(from: 0, to: 0.85)
    let arrived = pose.flight.ramp(from: 0.1, to: 0.5) * (1 - pose.dock.ramp(from: 0.46, to: 0.72))
    let page = geometry.page(pose)
    content
      .clipShape(LiveStageWindow(rect: page.window, corner: geometry.corner(pose) / page.scale))
      .opacity(Double(lit * arrived))
      .scaleEffect(page.scale, anchor: .topLeading)
      .offset(x: page.origin.x, y: page.origin.y)
  }
}

// The page and its light show through the sheet and nowhere else.
private struct LiveStageWindow: Shape {
  let rect: CGRect
  let corner: CGFloat

  func path(in _: CGRect) -> Path {
    Path(roundedRect: rect, cornerRadius: corner, style: .continuous)
  }
}

struct LiveStageDarkness: LiveStagePart {
  var pose: LiveStagePose

  func body(content: Content) -> some View {
    content.opacity(Double(pose.lights.ramp(from: 0, to: 0.9)))
  }
}

struct LiveStageBarPlacement: LiveStagePart {
  var pose: LiveStagePose
  let geometry: LiveStageGeometry

  func body(content: Content) -> some View {
    let bar = geometry.bar
    content
      .frame(width: bar.width, height: bar.height)
      .opacity(Double(pose.dock.ramp(from: 0.8, to: 0.97)))
      .offset(x: bar.minX, y: max(geometry.sheet(pose).minY, 0))
  }
}

// The app behind darkens while the page comes over it. It keeps its size: scaled, the navigation bars take the
// status bar for free room and stay there.
struct LiveStageBackstage: LiveStagePart {
  var pose: LiveStagePose

  func body(content: Content) -> some View {
    content.overlay {
      Color.black.opacity(0.6 * pose.flight.unit * (1 - pose.dock.unit)).ignoresSafeArea().allowsHitTesting(false)
    }
  }
}
