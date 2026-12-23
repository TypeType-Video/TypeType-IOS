import SwiftUI

struct LiveSponsorBlockTimeRow: View {
  let title: LocalizedStringKey
  @Binding var text: String
  let now: () -> String

  var body: some View {
    HStack(spacing: LiveSpace.small) {
      Text(title).accessibilityHidden(true)
      TextField("0:00", text: $text)
        .multilineTextAlignment(.trailing)
        .monospacedDigit()
        .keyboardType(.numbersAndPunctuation)
        .autocorrectionDisabled()
        .submitLabel(.done)
        .accessibilityLabel(Text(title))
      Button("Now") { text = now() }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .accessibilityHint("Uses the current moment of the video.")
    }
  }
}

struct LiveSponsorBlockSegmentRow: View {
  @Environment(\.dynamicTypeSize) private var typeSize
  let segment: LiveSponsorBlockSegment
  let choice: LiveSponsorBlockVote
  let canVote: Bool
  let onSeek: () -> Void
  let onVote: (LiveSponsorBlockVote) -> Void

  var body: some View {
    let layout = typeSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
      : AnyLayout(HStackLayout(spacing: 12))
    layout {
      Button(action: onSeek) {
        HStack(spacing: LiveSpace.small) {
          Circle()
            .fill(LiveSponsorBlockPalette.color(for: segment.category))
            .frame(width: 10, height: 10)
            .accessibilityHidden(true)
          VStack(alignment: .leading, spacing: 2) {
            Text(LiveSponsorBlockPolicy.title(for: segment.category)).foregroundStyle(Color.primary)
            Text(verbatim: times).font(.footnote.monospacedDigit()).foregroundStyle(Color.secondary)
          }
          Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
      }
      .accessibilityElement(children: .combine)
      .accessibilityHint("Plays the video from this segment.")
      if canVote {
        HStack(spacing: LiveSpace.hair) {
          voteButton(.up, "This segment is right", "hand.thumbsup")
          voteButton(.down, "This segment is wrong", "hand.thumbsdown")
        }
      }
    }
    .buttonStyle(.borderless)
  }

  private func voteButton(_ vote: LiveSponsorBlockVote, _ label: LocalizedStringKey, _ icon: String) -> some View {
    Button { onVote(vote) } label: {
      Image(systemName: choice == vote ? "\(icon).fill" : icon)
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Rectangle())
    }
    .foregroundStyle(choice == vote ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
    .accessibilityLabel(label)
    .accessibilityAddTraits(choice == vote ? .isSelected : [])
  }

  private var times: String {
    let start = LiveSponsorBlockTime.text(segment.startTime)
    return segment.isPoint ? start : "\(start) – \(LiveSponsorBlockTime.text(segment.endTime))"
  }
}
