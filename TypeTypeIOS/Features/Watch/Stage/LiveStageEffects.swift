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
    let base = geometry.isFullscreen ? geometry.screen : geometry.pageVideo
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
    let rect = geometry.sheet(pose)
    content
      .frame(width: rect.width, height: rect.height)
      .clipShape(RoundedRectangle(cornerRadius: geometry.corner(pose), style: .continuous))
      .opacity(Double(1 - pose.dock.ramp(from: 0.9, to: 1)))
      .offset(x: rect.minX, y: rect.minY)
  }
}

struct LiveStagePagePlacement: LiveStagePart {
  var pose: LiveStagePose
  let geometry: LiveStageGeometry

  func body(content: Content) -> some View {
    let lit = 1 - pose.lights.ramp(from: 0, to: 0.85)
    let arrived = pose.flight.ramp(from: 0.2, to: 0.8) * (1 - pose.dock.ramp(from: 0.55, to: 0.86))
    let shift = geometry.isFullscreen ? 0 : geometry.video(LiveStagePose(dock: pose.dock, flight: pose.flight)).maxY - geometry.pageVideo.maxY
    content
      .clipShape(LiveStageFloor(height: geometry.isFullscreen ? geometry.size.height : geometry.sheet(pose).maxY - shift))
      .opacity(Double(lit * arrived))
      .offset(y: shift)
  }
}

// The page ends where the sheet under it ends.
private struct LiveStageFloor: Shape {
  let height: CGFloat

  func path(in rect: CGRect) -> Path {
    Path(CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: min(max(height, 0), rect.height)))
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
