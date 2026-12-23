import SwiftUI

// What tells one live from another at a glance: it is on, how many watch, for how long.
struct LiveTwitchOnAir: View {
  let stream: LiveTwitchStream
  var showsDuration = true

  var body: some View {
    HStack(spacing: LiveSpace.tight) {
      Circle().fill(.red).frame(width: 7, height: 7)
      Text(verbatim: ([LiveTwitchFormat.count(stream.viewers)] + duration).joined(separator: " · "))
        .monospacedDigit()
    }
    .liveText(.detail).fontWeight(.semibold)
    .foregroundStyle(.white)
    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    .padding(.horizontal, LiveSpace.tight)
    .padding(.vertical, 3)
    .background(.black.opacity(0.72), in: Capsule())
    .accessibilityHidden(true)
  }

  private var duration: [String] {
    guard showsDuration, let elapsed = LiveTwitchFormat.elapsed(since: stream.startedAt) else { return [] }
    return [elapsed]
  }
}
