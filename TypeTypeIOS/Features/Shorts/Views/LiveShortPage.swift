import SwiftUI

struct LiveShortPage: View {
  let short: LiveVideoItem
  let controller: LivePlayerController?
  let isCurrent: Bool
  let insets: EdgeInsets
  let dependencies: AppDependencies
  let onToggle: () -> Void
  let onMove: (Int) -> Void
  let onChannel: () -> Void
  let onComments: (() -> Void)?

  @StateObject private var scrub = LiveScrub()

  private static let railWidth: CGFloat = 76

  var body: some View {
    GeometryReader { proxy in
      let column = min(proxy.size.width, proxy.size.height * 9 / 16)
      // On a wide screen the buttons sit beside the picture instead of over it.
      let hasRoomBeside = proxy.size.width >= column + Self.railWidth * 2
      let spare = max(proxy.size.height - column * 16 / 9, 0)
      ZStack(alignment: .top) {
        light
        picture
          .frame(width: column, height: column * 16 / 9)
          .overlay(alignment: .top) { shade.frame(height: insets.top + LiveSpace.wide) }
          // From the very top of the screen: the room left under the picture is where the words are.
          .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: corner(spare), bottomTrailingRadius: corner(spare), style: .continuous))
      }
      .frame(width: proxy.size.width, height: proxy.size.height, alignment: .top)
      .overlay(alignment: .bottom) {
        words(trailing: hasRoomBeside ? LiveSpace.regular : Self.railWidth)
          .overlay(alignment: .bottomTrailing) {
            LiveShortActions(short: short, isCurrent: isCurrent, dependencies: dependencies, onChannel: onChannel, onComments: onComments)
              .frame(width: Self.railWidth)
              .padding(.bottom, insets.bottom + LiveShortProgress.height + LiveSpace.tight)
              .offset(x: hasRoomBeside ? Self.railWidth : 0)
              .opacity(scrub.isActive ? 0 : 1)
          }
          .frame(width: column)
      }
      .liveMotion(.quick, value: scrub.isActive)
    }
    .background(Color.black)
    .accessibilityHidden(!isCurrent)
  }

  private func corner(_ spare: CGFloat) -> CGFloat { spare > 0 ? LiveRadius.card : 0 }

  // The hour and the way back stay readable over a bright picture.
  private var shade: some View {
    LinearGradient(colors: [.black.opacity(0.5), .clear], startPoint: .top, endPoint: .bottom).allowsHitTesting(false)
  }

  // The picture lights the room around it.
  private var light: some View {
    LiveRemoteImage(url: short.thumbnail)
      .blur(radius: 60, opaque: true)
      .overlay(Color.black.opacity(0.5))
      .clipped()
      .allowsHitTesting(false)
      .accessibilityHidden(true)
  }

  private var picture: some View {
    ZStack {
      LiveRemoteImage(url: short.thumbnail)
        .allowsHitTesting(false)
      if let controller {
        LiveShortSurface(controller: controller)
        LiveShortClock(controller: controller, scrub: scrub)
      }
    }
    .contentShape(Rectangle())
    .onTapGesture(perform: onToggle)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text(verbatim: "\(title), \(short.uploaderName)"))
    .accessibilityHint("Plays or pauses.")
    .accessibilityAddTraits([.isButton, .startsMediaSession])
    .accessibilityAction(.default, onToggle)
    .accessibilityAction(named: "Next Short") { onMove(1) }
    .accessibilityAction(named: "Previous Short") { onMove(-1) }
    .accessibilityIdentifier(isCurrent ? "live.shorts.current" : "live.shorts.page")
  }

  private func words(trailing: CGFloat) -> some View {
    VStack(alignment: .leading, spacing: 0) {
      VStack(alignment: .leading, spacing: LiveSpace.hair) {
        Button(action: onChannel) {
          HStack(spacing: LiveSpace.tight) {
            LiveRemoteImage(url: short.uploaderAvatar)
              .frame(width: 32, height: 32)
              .clipShape(Circle())
            Text(verbatim: short.uploaderName).liveText(.strong).lineLimit(1)
          }
          .frame(minHeight: LiveTarget.minimum)
          .contentShape(Rectangle())
        }
        .disabled(short.uploaderURL.isEmpty)
        .accessibilityLabel(Text(verbatim: short.uploaderName))
        .accessibilityHint("Opens the channel.")
        .accessibilityIdentifier("live.shorts.channel")
        Text(verbatim: title)
          .liveText(.text)
          .lineLimit(3)
          .accessibilityHidden(true)
      }
      .padding(.trailing, trailing - LiveSpace.regular)
      .opacity(scrub.isActive ? 0 : 1)
      if let controller {
        LiveShortProgress(controller: controller, scrub: scrub)
      } else {
        Color.clear.frame(height: LiveShortProgress.height)
      }
    }
    .buttonStyle(.plain)
    .foregroundStyle(.white)
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(.horizontal, LiveSpace.regular)
    .padding(.top, 60)
    .padding(.bottom, insets.bottom)
    .background {
      LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .top, endPoint: .bottom)
        .allowsHitTesting(false)
    }
  }

  private var title: String {
    dependencies.deArrowStore.branding(for: short).title
  }
}
