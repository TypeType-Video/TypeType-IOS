import SwiftUI

enum LiveChannelRing {
  case none
  case new
  case live
}

struct LiveChannelRingAvatar: View {
  let url: URL?
  let ring: LiveChannelRing
  @Environment(\.themePalette) private var palette

  var body: some View {
    LiveRemoteImage(url: url, contentMode: .fill)
      .frame(width: 60, height: 60)
      .clipShape(Circle())
      .padding(4)
      .overlay { Circle().strokeBorder(color, lineWidth: ring == .none ? 1 : 2.5) }
      .overlay(alignment: .bottom) {
        if ring == .live { badge }
      }
      .padding(.bottom, 4)
      .accessibilityHidden(true)
  }

  private var color: Color {
    switch ring {
    case .none: return .secondary.opacity(0.25)
    case .new: return palette.accent
    case .live: return .red
    }
  }

  private var badge: some View {
    Text("LIVE")
      .font(.system(size: 9, weight: .heavy))
      .foregroundStyle(.white)
      .padding(.horizontal, 5)
      .padding(.vertical, 1)
      .background(Color.red, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
      .overlay {
        RoundedRectangle(cornerRadius: 4, style: .continuous).strokeBorder(palette.background, lineWidth: 1.5)
      }
      .offset(y: 6)
  }
}

struct LiveChannelRingLabel: View {
  let name: String
  let url: URL?
  let ring: LiveChannelRing
  @ScaledMetric(relativeTo: .footnote) private var width = 72.0

  var body: some View {
    VStack(spacing: 6) {
      LiveChannelRingAvatar(url: url, ring: ring)
      Text(verbatim: name)
        .liveText(.detail)
        .foregroundStyle(ring == .none ? Color.secondary : Color.primary)
        .lineLimit(1)
        .frame(width: width)
    }
    .contentShape(Rectangle())
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text(verbatim: name))
    .accessibilityValue(value)
  }

  private var value: Text {
    switch ring {
    case .none: return Text(verbatim: "")
    case .new: return Text("New videos")
    case .live: return Text("Live")
    }
  }
}
