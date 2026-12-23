import SwiftUI

struct LiveTwitchPinnedCard: View {
  let pinned: LiveTwitchPinnedMessage
  let onHide: () -> Void
  @State private var expanded = false

  var body: some View {
    HStack(alignment: .top, spacing: LiveSpace.tight) {
      Image(systemName: "pin.fill").liveText(.detail).foregroundStyle(.secondary).accessibilityHidden(true)
      Button { expanded.toggle() } label: {
        VStack(alignment: .leading, spacing: 2) {
          if let by = pinned.pinnedBy {
            Text("Pinned by \(by)").liveText(.detail).foregroundStyle(.secondary)
          }
          Text(verbatim: "\(pinned.author): \(pinned.text)")
            .liveText(.detail)
            .lineLimit(expanded ? nil : 2)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
      }
      .buttonStyle(.plain)
      .accessibilityLabel(Text("Pinned message"))
      .accessibilityValue(Text(verbatim: "\(pinned.author): \(pinned.text)"))
      .accessibilityHint(expanded ? Text("Shows less of the message.") : Text("Shows the whole message."))
      Button(action: onHide) { Image(systemName: "xmark").liveText(.detail) }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .accessibilityLabel(Text("Hide"))
    }
    .padding(LiveSpace.small)
    .background(.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous))
  }
}

struct LiveTwitchPollCard: View {
  let poll: LiveTwitchPoll
  let canVote: Bool
  let voted: Bool
  let onVote: (LiveTwitchPollChoice) -> Void
  let onHide: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: LiveSpace.tight) {
      HStack {
        Label(poll.isActive ? "Poll" : "Poll ended", systemImage: "chart.bar.fill")
          .liveText(.detail).fontWeight(.semibold)
          .foregroundStyle(.secondary)
        Spacer()
        Text("\(poll.votes) votes").liveText(.detail).foregroundStyle(.secondary)
        Button(action: onHide) { Image(systemName: "xmark").liveText(.detail) }
          .buttonStyle(.plain)
          .foregroundStyle(.secondary)
          .accessibilityLabel(Text("Hide"))
      }
      Text(verbatim: poll.title).liveText(.strong)
      ForEach(poll.choices) { choice in
        let percent = LiveTwitchChatText.percent(choice, in: poll)
        Button { onVote(choice) } label: {
          ZStack(alignment: .leading) {
            GeometryReader { proxy in
              RoundedRectangle(cornerRadius: LiveSpace.tight, style: .continuous).fill(Color.primary.opacity(0.16))
                .frame(width: proxy.size.width * CGFloat(percent) / 100)
            }
            HStack {
              Text(verbatim: choice.title).liveText(.detail)
              Spacer()
              Text(verbatim: "\(percent)%").liveText(.detail).monospacedDigit()
            }
            .padding(.horizontal, LiveSpace.tight)
          }
          .frame(minHeight: LiveTarget.minimum)
          .background(.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: LiveSpace.tight, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!canVote || voted || !poll.isActive)
        .accessibilityLabel(Text("Vote for \(choice.title) (\(percent)%)"))
      }
    }
    .padding(LiveSpace.small)
    .background(.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous))
  }
}

struct LiveTwitchChatModes: View {
  let room: LiveTwitchRoomState

  var body: some View {
    let modes = LiveTwitchChatText.modes(room)
    if !modes.isEmpty {
      Text(verbatim: modes.joined(separator: " · "))
        .liveText(.detail).fontWeight(.semibold)
        .foregroundStyle(.secondary)
    }
  }
}
