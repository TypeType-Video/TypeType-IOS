import SwiftUI

// The picture stays where the phone left it, dimmed, and its controls act on the TV.
struct LiveTVHandoffOverlay: View {
  @ObservedObject var handoff: LiveTVHandoff
  var isMini = false
  var isFullscreen = false
  var sideInset: CGFloat = 0
  // Nil when the page already shows it under the picture.
  var timelineIcon: LiveSeekbarIcon?
  let onLeave: () -> Void
  @State private var showsRemote = false

  var body: some View {
    ZStack {
      Color.black.opacity(0.66).contentShape(Rectangle()).onTapGesture {}
      if isMini {
        Image(systemName: "tv").font(.title3.weight(.semibold)).accessibilityHidden(true)
      } else {
        VStack(spacing: 0) {
          top
          Spacer(minLength: 0)
          middle
          Spacer(minLength: 0)
          bottom
        }
        .padding(.horizontal, LiveSpace.tight + (isFullscreen ? sideInset : 0))
        .padding(.vertical, isFullscreen ? LiveSpace.small : 0)
      }
    }
    .foregroundStyle(.white)
    .environment(\.colorScheme, .dark)
    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    .liveMotion(.quick, value: handoff.phase)
    .onChange(of: handoff.phase) { AccessibilityNotification.Announcement(status).post() }
    .sheet(isPresented: $showsRemote) {
      NavigationStack {
        LiveRemoteControllerView(device: handoff.remote.state, service: handoff.service, streams: handoff.streams)
          .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { showsRemote = false } } }
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("live.player.tv")
  }

  private var status: String {
    switch handoff.phase {
    case .opening: String(localized: "Opening on \(handoff.deviceName)")
    case .playing: String(localized: "Playing on \(handoff.deviceName)")
    }
  }

  private var top: some View {
    HStack(spacing: LiveSpace.hair) {
      if isFullscreen {
        LiveOverPictureButton(
          icon: "arrow.down.right.and.arrow.up.left", label: "Exit full screen", identifier: "live.player.tv.leave", action: onLeave
        )
      } else {
        LiveOverPictureButton(icon: "chevron.down", label: "Minimize player", identifier: "live.player.tv.leave", action: onLeave)
      }
      Spacer(minLength: 0)
      if handoff.phase == .playing {
        LiveOverPictureButton(icon: "av.remote", label: "TV remote", identifier: "live.player.tv.remote") { showsRemote = true }
      }
      Button { handoff.takeBack() } label: {
        Text("Play here")
          .liveText(.strong)
          .lineLimit(1)
          .padding(.horizontal, LiveSpace.small)
          .frame(minHeight: 34)
          .background(.white.opacity(0.2), in: Capsule())
          .frame(minHeight: LiveTarget.minimum)
          .contentShape(Rectangle())
      }
      .buttonStyle(LivePressStyle(scale: 0.95))
      .accessibilityHint(Text("Pauses the TV and goes on here."))
      .accessibilityIdentifier("live.player.tv.take-back")
    }
  }

  private var middle: some View {
    VStack(spacing: LiveSpace.tight) {
      Label { Text(verbatim: status).lineLimit(1) } icon: { Image(systemName: "tv") }
        .liveText(.strong)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: status))
        .accessibilityIdentifier("live.player.tv.status")
      switch handoff.phase {
      case .opening:
        ProgressView().controlSize(.large).tint(.white).frame(height: 60)
      case .playing:
        transport
      }
    }
  }

  private var transport: some View {
    HStack(spacing: LiveSpace.section) {
      if handoff.duration > 0 {
        control("gobackward.10", Text("Back 10 seconds"), size: 26, identifier: "back") { handoff.skip(-10) }
      }
      control(
        handoff.isPlaying ? "pause.fill" : "play.fill", handoff.isPlaying ? Text("Pause") : Text("Play"), size: 38, identifier: "play-pause",
        action: handoff.toggle
      )
      if handoff.duration > 0 {
        control("goforward.10", Text("Forward 10 seconds"), size: 26, identifier: "forward") { handoff.skip(10) }
      }
    }
  }

  private func control(_ symbol: String, _ label: Text, size: CGFloat, identifier: String, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Image(systemName: symbol)
        .font(.system(size: size, weight: .semibold))
        .contentTransition(.symbolEffect(.replace))
        .frame(width: 60, height: 60)
        .contentShape(Circle())
    }
    .buttonStyle(LivePressStyle())
    .accessibilityLabel(label)
    .accessibilityIdentifier("live.player.tv.\(identifier)")
  }

  @ViewBuilder private var bottom: some View {
    if let timelineIcon, handoff.duration > 0 {
      LiveTVTimeline(handoff: handoff, icon: timelineIcon).padding(.horizontal, LiveSpace.tight)
    } else {
      Color.clear.frame(height: LiveTarget.minimum)
    }
  }
}
