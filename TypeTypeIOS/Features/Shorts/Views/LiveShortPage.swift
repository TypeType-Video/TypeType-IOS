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

  private static let railWidth: CGFloat = 76

  var body: some View {
    GeometryReader { proxy in
      let column = min(proxy.size.width, proxy.size.height * 9 / 16)
      // On a wide screen the buttons sit beside the picture instead of over it.
      let hasRoomBeside = proxy.size.width >= column + Self.railWidth * 2
      ZStack {
        Color.black
        picture
          .frame(width: column)
          .overlay(alignment: .bottom) { caption(trailing: hasRoomBeside ? 16 : Self.railWidth) }
          .overlay(alignment: .bottomTrailing) {
            LiveShortActions(short: short, isCurrent: isCurrent, dependencies: dependencies, onChannel: onChannel, onComments: onComments)
              .frame(width: Self.railWidth)
              .padding(.bottom, insets.bottom + 28)
              .offset(x: hasRoomBeside ? Self.railWidth : 0)
          }
      }
    }
    .accessibilityHidden(!isCurrent)
  }

  private var picture: some View {
    ZStack {
      LiveRemoteImage(url: short.thumbnail)
        .aspectRatio(9 / 16, contentMode: .fit)
        .allowsHitTesting(false)
      if let controller { LiveShortSurface(controller: controller) }
    }
    .frame(maxHeight: .infinity)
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

  private func caption(trailing: CGFloat) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      Button(action: onChannel) {
        HStack(spacing: 8) {
          LiveRemoteImage(url: short.uploaderAvatar)
            .frame(width: 32, height: 32)
            .clipShape(Circle())
          Text(verbatim: short.uploaderName).font(.subheadline.weight(.semibold)).lineLimit(1)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
      }
      .disabled(short.uploaderURL.isEmpty)
      .accessibilityLabel(Text(verbatim: short.uploaderName))
      .accessibilityHint("Opens the channel.")
      .accessibilityIdentifier("live.shorts.channel")
      Text(verbatim: title)
        .font(.subheadline)
        .lineLimit(3)
        .accessibilityHidden(true)
      if let controller { LiveShortProgress(controller: controller) } else { Color.clear.frame(height: 24) }
    }
    .buttonStyle(.plain)
    .foregroundStyle(.white)
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(.leading, 16)
    .padding(.trailing, trailing)
    .padding(.top, 60)
    .padding(.bottom, insets.bottom + 4)
    .background {
      LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .top, endPoint: .bottom)
        .allowsHitTesting(false)
    }
  }

  private var title: String {
    dependencies.deArrowStore.branding(for: short).title
  }
}
