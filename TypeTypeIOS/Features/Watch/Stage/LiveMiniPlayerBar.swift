import SwiftUI

// The bar around the docked picture. The picture itself is the player of the page, laid over the empty slot.
struct LiveMiniPlayerBar: View {
  @ObservedObject var controller: LivePlayerController
  let video: LiveVideoItem
  let geometry: LiveStageGeometry
  let onExpand: () -> Void
  let onClose: () -> Void

  var body: some View {
    Group {
      if geometry.isWide {
        VStack(spacing: 0) {
          Color.clear.frame(height: geometry.barVideo.height)
          row.padding(.leading, LiveSpace.regular)
        }
      } else {
        row.padding(.leading, geometry.barVideo.width + LiveStageGeometry.barInset + LiveSpace.small)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background { LiveBarGlass(cornerRadius: LiveRadius.card) }
    .overlay(alignment: .bottom) { progress }
    .contentShape(RoundedRectangle(cornerRadius: LiveRadius.card, style: .continuous))
    .onTapGesture(perform: onExpand)
    .hoverEffect(.highlight)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("live.miniplayer")
  }

  private var name: String? { [controller.stream?.title, video.title].compactMap { $0 }.first { !$0.isEmpty } }

  // A video opened from a link has no name until the server answers.
  private var title: String { name ?? String(localized: "The video is getting ready") }

  private var isPlaying: Bool { controller.tvHandoff?.isPlaying ?? (controller.state == .playing) }

  private var detail: String? {
    if let tv = controller.tvHandoff {
      return tv.phase == .opening ? String(localized: "Opening on \(tv.deviceName)") : String(localized: "Playing on \(tv.deviceName)")
    }
    if name != nil, [.idle, .loading].contains(controller.state) { return String(localized: "The video is getting ready") }
    return video.uploaderName.isEmpty ? nil : video.uploaderName
  }

  private var row: some View {
    HStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 1) {
        Text(verbatim: title)
          .font(.subheadline.weight(.semibold))
          .lineLimit(1)
        if let detail {
          Text(verbatim: detail)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
      }
      .dynamicTypeSize(...DynamicTypeSize.accessibility1)
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityElement(children: .combine)
      .accessibilityAddTraits(.isButton)
      .accessibilityLabel("Expand player")
      .accessibilityValue(Text(verbatim: title))
      .accessibilityAction(.default, onExpand)
      .accessibilityIdentifier("live.miniplayer.open")

      button(
        isPlaying ? "pause.fill" : "play.fill",
        label: isPlaying ? "Pause" : "Play",
        identifier: "live.miniplayer.playback",
        action: controller.togglePlayback
      )
      .contentTransition(.symbolEffect(.replace))
      button("xmark", label: "Close player", identifier: "live.miniplayer.close", action: onClose)
    }
    .padding(.trailing, LiveSpace.hair)
    .frame(maxHeight: .infinity)
  }

  private func button(
    _ icon: String, label: LocalizedStringKey, identifier: String, action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      Image(systemName: icon)
        .font(.system(size: 18, weight: .semibold))
        .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(label)
    .accessibilityIdentifier(identifier)
  }

  private var position: TimeInterval { controller.tvHandoff?.position(at: .now) ?? controller.position }

  @ViewBuilder private var progress: some View {
    if !controller.isLiveStream, controller.duration > 0 {
      GeometryReader { proxy in
        Capsule()
          .fill(.tint)
          .frame(width: proxy.size.width * CGFloat(min(max(position / controller.duration, 0), 1)))
      }
      .frame(height: 2)
      .padding(.horizontal, LiveRadius.card)
      .accessibilityHidden(true)
    }
  }
}

struct LiveBarGlass: View {
  let cornerRadius: CGFloat
  @Environment(\.themePalette) private var palette

  var body: some View {
    let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    if #available(iOS 26.0, *) {
      Color.clear.glassEffect(.regular, in: shape)
    } else {
      shape.fill(.regularMaterial)
        .overlay { shape.fill(palette.groupedSurface.opacity(0.7)) }
        .overlay { shape.strokeBorder(.primary.opacity(0.08), lineWidth: 0.5) }
        .shadow(color: .black.opacity(0.18), radius: 12, y: 4)
    }
  }
}
