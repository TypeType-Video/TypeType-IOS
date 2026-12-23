import SwiftUI

struct LiveTelevisionAntenna: Shape {
  func path(in rect: CGRect) -> Path {
    let unit = rect.width / 256
    return Path { path in
      path.move(to: CGPoint(x: 80 * unit, y: 24 * unit))
      path.addLine(to: CGPoint(x: 128 * unit, y: 72 * unit))
      path.addLine(to: CGPoint(x: 176 * unit, y: 24 * unit))
    }
  }
}

struct LiveTelevisionCabinet: Shape {
  func path(in rect: CGRect) -> Path {
    let unit = rect.width / 256
    return Path { path in
      path.addRoundedRect(
        in: CGRect(x: 32 * unit, y: 72 * unit, width: 192 * unit, height: 136 * unit),
        cornerSize: CGSize(width: 8 * unit, height: 8 * unit)
      )
      path.move(to: CGPoint(x: 152 * unit, y: 72 * unit))
      path.addLine(to: CGPoint(x: 152 * unit, y: 208 * unit))
    }
  }
}

struct LiveTelevisionKnob: View {
  let unit: CGFloat
  let angle: Double

  var body: some View {
    Circle()
      .fill(.tint)
      .overlay(alignment: .top) {
        Capsule().fill(.background).frame(width: unit * 5, height: unit * 11).padding(.top, unit * 2)
      }
      .frame(width: unit * 28, height: unit * 28)
      .rotationEffect(.degrees(angle))
  }
}

// The plug lies on the floor, in front of the set.
struct LiveTelevisionCord: View {
  let unit: CGFloat

  var body: some View {
    ZStack(alignment: .topLeading) {
      Path { path in
        path.move(to: CGPoint(x: 200 * unit, y: 208 * unit))
        path.addCurve(
          to: CGPoint(x: 92 * unit, y: 238 * unit),
          control1: CGPoint(x: 206 * unit, y: 262 * unit), control2: CGPoint(x: 140 * unit, y: 212 * unit)
        )
      }
      .stroke(.tint, style: StrokeStyle(lineWidth: unit * 8, lineCap: .round))
      Path { path in
        path.addRoundedRect(
          in: CGRect(x: 66 * unit, y: 227 * unit, width: 26 * unit, height: 22 * unit),
          cornerSize: CGSize(width: 5 * unit, height: 5 * unit)
        )
        path.addRect(CGRect(x: 54 * unit, y: 231 * unit, width: 12 * unit, height: 4 * unit))
        path.addRect(CGRect(x: 54 * unit, y: 241 * unit, width: 12 * unit, height: 4 * unit))
      }
      .fill(.tint)
    }
  }
}
