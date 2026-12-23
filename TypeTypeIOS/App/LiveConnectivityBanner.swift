import SwiftUI

// One quiet line above every page while the network or the instance is away.
struct LiveConnectivityBanner: View {
  let instanceUnavailable: Bool
  let onOpenDownloads: () -> Void
  let onRetry: () -> Void
  @Environment(\.verticalSizeClass) private var heightClass
  @Environment(\.themePalette) private var palette

  var body: some View {
    if heightClass != .compact {
      HStack(spacing: LiveSpace.tight) {
        LiveLittleTelevision(state: instanceUnavailable ? .snow : .unplugged, size: 26)
        Text(instanceUnavailable ? "Instance unavailable" : "You are offline")
          .liveText(.strong)
          .lineLimit(1)
          .minimumScaleFactor(0.8)
          .frame(maxWidth: .infinity, alignment: .leading)
          .accessibilityIdentifier("live.connectivity.banner")
        if instanceUnavailable {
          button("Try again", action: onRetry).accessibilityLabel("Retry instance connection")
        }
        button("Downloads", action: onOpenDownloads)
      }
      .dynamicTypeSize(...DynamicTypeSize.accessibility1)
      .padding(.horizontal, LiveSpace.regular)
      .background { palette.surface.ignoresSafeArea(edges: .top) }
      .accessibilityElement(children: .contain)
    }
  }

  private func button(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Text(title)
        .liveText(.strong)
        .foregroundStyle(palette.accent)
        .padding(.horizontal, LiveSpace.tight)
        .frame(minHeight: LiveTarget.minimum)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
  }
}
