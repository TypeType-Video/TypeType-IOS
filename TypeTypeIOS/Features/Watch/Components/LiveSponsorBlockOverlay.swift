import SwiftUI

struct LiveSponsorBlockOverlay: View {
  @ObservedObject var controller: LivePlayerController
  var fillsAvailableSpace = true

  var body: some View {
    Group {
      if fillsAvailableSpace {
        timeline
          .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .topLeading
          )
      } else {
        timeline
      }
    }
    // Keep a minimal size: Auto Layout collapses the host to 0 x 0 and the next banner cannot appear.
    .padding(1)
  }

  private var timeline: some View {
    TimelineView(
      .animation(
        minimumInterval: 0.25,
        paused: controller.state != .playing && controller.state != .paused
      )
    ) { _ in
      VStack(alignment: .trailing, spacing: LiveSpace.tight) {
        // The notice already names the segment it left.
        if controller.sponsorBlockShowCurrentSegment, controller.sponsorBlockNotice == nil,
          let window = controller.activeSponsorBlockWindow(
            at: controller.precisePosition
          ) {
          banner(for: window)
        }
        if let notice = controller.sponsorBlockNotice {
          automaticNotice(notice)
        }
      }
      .liveMotion(.quick, value: controller.sponsorBlockNotice)
    }
  }

  // Same notice as the Android player: shown for 2.6 s after every automatic skip or mute.
  private func automaticNotice(_ notice: LiveSponsorBlockNotice) -> some View {
    HStack(spacing: LiveSpace.tight) {
      Circle()
        .fill(LiveSponsorBlockPalette.color(for: notice.category))
        .frame(width: 8, height: 8)
      VStack(alignment: .leading, spacing: 1) {
        (notice.muted ? Text("Muted automatically") : Text("Skipped automatically"))
          .liveText(.strong)
        Text(LiveSponsorBlockPolicy.title(for: notice.category))
          .liveText(.detail)
          .foregroundStyle(.white.opacity(0.68))
      }
    }
    .foregroundStyle(.white)
    .padding(.horizontal, LiveSpace.small)
    .padding(.vertical, LiveSpace.tight)
    .background(.black.opacity(0.82), in: RoundedRectangle(cornerRadius: LiveRadius.thumbnail, style: .continuous))
    .fixedSize()
    .transition(.opacity)
    .task(id: notice.id) {
      try? await Task.sleep(for: .milliseconds(2_600))
      guard !Task.isCancelled, controller.sponsorBlockNotice?.id == notice.id else { return }
      controller.sponsorBlockNotice = nil
    }
    .accessibilityElement(children: .combine)
  }

  private func banner(
    for window: LiveSponsorBlockWindow
  ) -> some View {
    HStack(spacing: LiveSpace.tight) {
      Image(systemName: "flag.fill")
        .foregroundStyle(.green)
      VStack(alignment: .leading, spacing: 1) {
        Text(
          LiveSponsorBlockPolicy.title(
            for: window.segment.category
          )
        )
        .liveText(.detail).fontWeight(.semibold)
        .lineLimit(1)
        Text("SponsorBlock")
          .liveText(.detail)
          .foregroundStyle(.white.opacity(0.65))
      }
      .layoutPriority(1)
      if controller.canManuallySkipSponsorBlock(window) {
        Button {
          controller.seek(to: window.end)
        } label: {
          Label("Skip", systemImage: "forward.end.fill")
            .liveText(.detail).fontWeight(.semibold)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .tint(.white)
        .foregroundStyle(.black)
        .fixedSize()
      }
    }
    .foregroundStyle(.white)
    .padding(.horizontal, LiveSpace.small)
    .padding(.vertical, LiveSpace.tight)
    .background(.black.opacity(0.76), in: Capsule())
    .overlay {
      Capsule().stroke(.white.opacity(0.16), lineWidth: 0.5)
    }
    .shadow(color: .black.opacity(0.28), radius: 8, y: 3)
    .fixedSize(horizontal: true, vertical: true)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("live.player.sponsorblock")
  }
}
