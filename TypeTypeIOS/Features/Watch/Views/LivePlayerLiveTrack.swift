import SwiftUI

// The bottom bar of a live: the whole broadcast from its start to now, the thumb at the live edge. Dragging back
// opens the recording at that moment, as on the web; without a recording only the live badge and the time remain.
struct LivePlayerLiveTrack: View {
  @ObservedObject var controller: LivePlayerController
  var tint: Color = .white
  var onHold: (Bool) -> Void = { _ in }
  let onRewind: (LiveTwitchArchive, TimeInterval) -> Void
  @State private var scrubPosition: TimeInterval?

  var body: some View {
    TimelineView(.periodic(from: .now, by: 1)) { context in
      HStack(spacing: LiveSpace.small) {
        if let scrubPosition, let range = rewindRange(now: context.date) {
          Text(verbatim: "-" + LiveTwitchFormat.clock(max(0, range - scrubPosition)))
            .frame(minWidth: 44, alignment: .leading)
        } else {
          liveBadge
        }
        if let archive, let range = rewindRange(now: context.date) {
          track(archive: archive, range: range)
        } else {
          Spacer(minLength: 0)
        }
        if let elapsed = elapsed(now: context.date) {
          Text(verbatim: LiveTwitchFormat.clock(elapsed))
            .accessibilityLabel(Text("Live for \(LiveTwitchFormat.clock(elapsed))"))
        }
      }
    }
  }

  private var live: LiveTwitchStream? {
    controller.stream?.twitchMedia?.live
  }

  private var archive: LiveTwitchArchive? {
    live?.archive
  }

  private var liveBadge: some View {
    LivePlayerLiveBadge(behind: controller.isBehindLiveEdge) {
      controller.goToLiveEdge()
      onHold(false)
    }
  }

  private func track(archive: LiveTwitchArchive, range: TimeInterval) -> some View {
    LiveTimeline(
      position: scrubPosition ?? range,
      duration: range,
      icon: LiveSeekbarIcon(settings: controller.settings),
      isScrubbing: scrubPosition != nil,
      tint: tint,
      onScrub: { target, _ in
        if scrubPosition == nil { onHold(true) }
        scrubPosition = target
      },
      onScrubEnded: { target in
        scrubPosition = nil
        onHold(false)
        if let position = LiveTwitchArchiveTime.rewindTarget(target, range: range) {
          onRewind(archive, position)
        }
      },
      onScrubCancelled: {
        guard scrubPosition != nil else { return }
        scrubPosition = nil
        onHold(false)
      }
    )
    .accessibilityLabel(Text("Go back in the live"))
    .accessibilityValue(Text("Live"))
    .accessibilityHint(Text("Moving back by more than 30 seconds opens the recording of this live."))
    .accessibilityAction(named: Text("Go back one minute")) {
      if let position = LiveTwitchArchiveTime.rewindTarget(range - 60, range: range) {
        onRewind(archive, position)
      }
    }
    .accessibilityIdentifier("live.player.live-track")
  }

  private func rewindRange(now: Date) -> TimeInterval? {
    guard let archive, let range = LiveTwitchArchiveTime.position(startedAt: archive.startedAt, now: now), range > 0 else {
      return nil
    }
    return range
  }

  private func elapsed(now: Date) -> TimeInterval? {
    guard let started = live.flatMap({ LiveTwitchFormat.date($0.startedAt) }) else { return nil }
    return max(0, now.timeIntervalSince(started))
  }
}

// Red at the live edge; grey and tappable once behind it, or from the recording of a live still going on.
struct LivePlayerLiveBadge: View {
  let behind: Bool
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      HStack(spacing: LiveSpace.hair) {
        Circle()
          .fill(behind ? Color.white.opacity(0.7) : Color.red)
          .frame(width: 7, height: 7)
        Text(behind ? "Go live" : "LIVE")
          .font(.caption2.weight(.heavy))
          .lineLimit(1)
      }
      .fixedSize()
      .padding(.horizontal, LiveSpace.tight)
      .padding(.vertical, LiveSpace.hair)
      .background(.ultraThinMaterial, in: Capsule())
      .environment(\.colorScheme, .dark)
      .padding(.vertical, LiveSpace.tight)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .disabled(!behind)
    .accessibilityLabel(behind ? Text("Go live") : Text("Live"))
    .accessibilityHint(behind ? Text("Jumps to the latest moment of the live.") : Text(verbatim: ""))
    .accessibilityIdentifier("live.player.live-edge")
  }
}
