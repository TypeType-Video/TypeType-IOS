import SwiftUI

// The television of the logo tells what the app is doing: looking for a picture, showing its test card when there is
// nothing, snowing on an error, unplugged without a network.
struct LiveLittleTelevision: View {
  enum State: Equatable {
    case zapping
    case testCard
    case snow
    case unplugged
    // Tuned to a server: its own picture is on the screen.
    case tuned(URL?)
  }

  let state: State
  var size: CGFloat = 132
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @SwiftUI.State private var turn = 0

  private var unit: CGFloat { size / 256 }
  private var moves: Bool { !reduceMotion && (state == .zapping || state == .snow) }

  var body: some View {
    ZStack(alignment: .topLeading) {
      screen
        .frame(width: unit * 111, height: unit * 127)
        .clipped()
        .offset(x: unit * 37, y: unit * 77)
        .transaction { $0.animation = nil }
      LiveTelevisionAntenna()
        .stroke(.tint, style: StrokeStyle(lineWidth: unit * 13, lineCap: .round))
        .rotationEffect(.degrees(tilt), anchor: UnitPoint(x: 0.5, y: 72 / 256))
      LiveTelevisionCabinet().stroke(.tint, lineWidth: unit * 13)
      LiveTelevisionKnob(unit: unit, angle: state == .zapping ? Double(turn) * 45 : 0)
        .offset(x: unit * 174, y: unit * 102)
      LiveTelevisionKnob(unit: unit, angle: state == .zapping ? Double(turn) * -15 : 0)
        .offset(x: unit * 174, y: unit * 150)
      if state == .unplugged { LiveTelevisionCord(unit: unit) }
    }
    .frame(width: size, height: size)
    .grayscale(state == .unplugged ? 1 : 0)
    .animation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.45), value: turn)
    .task(id: moves) {
      while moves {
        guard (try? await Task.sleep(for: .milliseconds(1_100))) != nil else { return }
        turn += 1
      }
    }
    .accessibilityHidden(true)
  }

  private var tilt: Double {
    switch state {
    case .zapping: turn == 0 ? 0 : Double(turn * 37 % 9 - 4)
    case .snow: turn == 0 ? 0 : Double(turn * 47 % 37 - 18)
    case .testCard, .tuned: 0
    case .unplugged: 24
    }
  }

  private var screen: some View {
    ZStack(alignment: .topTrailing) {
      Color.black
      switch state {
      case .zapping:
        LiveTelevisionChannel(number: turn % LiveTelevisionChannel.count, unit: unit)
        LiveTelevisionSnow(turn: turn, lasts: false, isStill: !moves)
      case .testCard:
        LiveTestCard()
      case .snow:
        LiveTelevisionSnow(turn: turn, lasts: true, isStill: !moves)
      case .unplugged:
        EmptyView()
      case let .tuned(logo):
        ZStack {
          LinearGradient(colors: [.white, Color(white: 0.82)], startPoint: .top, endPoint: .bottom)
          if let logo {
            LiveRemoteImage(url: logo, contentMode: .fit).padding(unit * 12)
          } else {
            Image(systemName: "checkmark").font(.system(size: unit * 56, weight: .bold)).foregroundStyle(.black.opacity(0.8))
          }
        }
      }
    }
  }
}

private struct LiveTelevisionChannel: View {
  static let count = 6
  let number: Int
  let unit: CGFloat

  private static let symbols = ["music.note", "globe.europe.africa.fill", "gamecontroller.fill", "film.fill", "sparkles", "soccerball"]
  private static let colors: [Color] = [.indigo, .teal, .orange, .pink, .purple, .green]

  var body: some View {
    ZStack(alignment: .topTrailing) {
      Self.colors[number]
      Image(systemName: Self.symbols[number])
        .font(.system(size: unit * 52, weight: .semibold))
        .foregroundStyle(.white.opacity(0.92))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
      Text(verbatim: String(format: "%02d", number + 1))
        .font(.system(size: unit * 20, weight: .bold, design: .monospaced))
        .foregroundStyle(.white)
        .padding(unit * 8)
    }
  }
}

private struct LiveTestCard: View {
  private static let bars: [Color] = [
    .white, .yellow, .cyan, .green, Color(red: 0.8, green: 0.1, blue: 0.8), .red, .blue,
  ]

  var body: some View {
    GeometryReader { proxy in
      VStack(spacing: 0) {
        HStack(spacing: 0) {
          ForEach(Self.bars.indices, id: \.self) { Self.bars[$0].opacity(0.85) }
        }
        .frame(height: proxy.size.height * 0.72)
        HStack(spacing: 0) {
          ForEach(0..<5, id: \.self) { step in Color(white: Double(step) / 4) }
        }
      }
    }
  }
}
