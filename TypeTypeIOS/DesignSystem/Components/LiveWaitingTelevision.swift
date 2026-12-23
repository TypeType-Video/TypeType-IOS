import SwiftUI

// The TypeType logo as a working television: it zaps through the channels, or looks for a signal when there is none.
struct LiveWaitingTelevision<Picture: View>: View {
  let channels: [LiveSubscription]
  let noSignal: Bool
  let size: CGFloat
  @ViewBuilder let picture: (LiveSubscription) -> Picture
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var turn = 0

  private var unit: CGFloat { size / 256 }
  private var tilt: Double { noSignal ? Double(turn * 47 % 37 - 18) : Double(turn * 37 % 9 - 4) }
  private var moves: Bool { !reduceMotion && (noSignal || channels.count > 1) }

  var body: some View {
    ZStack(alignment: .topLeading) {
      screen
      LiveTelevisionAntenna()
        .stroke(.tint, style: StrokeStyle(lineWidth: unit * 13, lineCap: .round))
        .rotationEffect(.degrees(turn == 0 ? 0 : tilt), anchor: UnitPoint(x: 0.5, y: 72 / 256))
      LiveTelevisionCabinet().stroke(.tint, lineWidth: unit * 13)
      LiveTelevisionKnob(unit: unit, angle: noSignal ? 0 : Double(turn) * 45).offset(x: unit * 174, y: unit * 102)
      LiveTelevisionKnob(unit: unit, angle: noSignal ? 0 : Double(turn) * -15).offset(x: unit * 174, y: unit * 150)
    }
    .frame(width: size, height: size)
    .animation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.45), value: turn)
    .task(id: moves) {
      while moves {
        guard (try? await Task.sleep(for: .milliseconds(1_100))) != nil else { return }
        turn += 1
      }
    }
    .accessibilityHidden(true)
  }

  private var screen: some View {
    ZStack(alignment: .topTrailing) {
      Color.black
      if !noSignal, !channels.isEmpty {
        let position = turn % channels.count
        // The next picture loads under the one on screen.
        channel(channels[(position + 1) % channels.count])
        channel(channels[position])
        Text(verbatim: String(format: "%02d", position + 1))
          .font(.system(size: unit * 20, weight: .bold, design: .monospaced))
          .foregroundStyle(.green)
          .shadow(color: .black, radius: unit * 3)
          .padding(.horizontal, unit * 8)
          .padding(.vertical, unit * 5)
      }
      LiveTelevisionSnow(turn: turn, lasts: noSignal, isStill: !moves)
    }
    .frame(width: unit * 111, height: unit * 127)
    .clipped()
    .offset(x: unit * 37, y: unit * 77)
    .transaction { $0.animation = nil }
  }

  private func channel(_ channel: LiveSubscription) -> some View {
    ZStack {
      Rectangle().fill(.tint)
      Text(verbatim: String(channel.name.prefix(1)).uppercased())
        .font(.system(size: unit * 48, weight: .bold))
        .foregroundStyle(.white)
      if !channel.avatarURL.isEmpty { picture(channel) }
    }
    .frame(width: unit * 111, height: unit * 127)
    .clipped()
    .id(channel.id)
  }
}
