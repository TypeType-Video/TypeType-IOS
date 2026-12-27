import SwiftUI

struct LiveTwitchDelayPill: View {
  @ObservedObject var controller: LivePlayerController
  let onHold: (Bool) -> Void
  @State private var figures = LiveStreamFigures()
  @State private var showsAll = false

  var body: some View {
    // Something has to be there before the first figure: on an empty view the measuring below may never start.
    ZStack {
      Color.clear.frame(width: 0, height: 0)
      if let delay = figures.delayText {
        Button { showsAll = true } label: { pill(delay) }
          .buttonStyle(LivePressStyle(scale: 0.94))
          .accessibilityLabel(Text("Delay behind the live"))
          .accessibilityValue(Text(verbatim: delay))
          .accessibilityHint(Text("Shows the delay, the picture, the bitrate and what is loaded ahead."))
          .accessibilityIdentifier("live.player.delay")
      }
    }
    .popover(isPresented: $showsAll, arrowEdge: .top) { LiveStreamFiguresCard(figures: figures) }
    .onChange(of: showsAll) { _, shown in onHold(shown) }
    .task {
      while !Task.isCancelled {
        figures = controller.liveFigures()
        try? await Task.sleep(for: .seconds(1))
      }
    }
  }

  private func pill(_ delay: String) -> some View {
    HStack(spacing: LiveSpace.hair + 2) {
      Circle()
        .fill(controller.isBehindLiveEdge ? Color.white.opacity(0.7) : .red)
        .frame(width: 7, height: 7)
      Text(verbatim: delay)
        .liveText(.detail).fontWeight(.semibold)
        .monospacedDigit()
        .lineLimit(1)
        .foregroundStyle(.white)
    }
    .fixedSize()
    .padding(.horizontal, LiveSpace.small)
    .padding(.vertical, 6)
    .modifier(LiveOverPictureGlass())
    .frame(minHeight: LiveTarget.minimum)
    .contentShape(Rectangle())
  }
}

// The picture under it can be any colour: the glass stays dark, and so do the words on it.
private struct LiveOverPictureGlass: ViewModifier {
  func body(content: Content) -> some View {
    Group {
      if #available(iOS 26.0, *) {
        content.background(.black.opacity(0.25), in: Capsule()).glassEffect(.regular, in: .capsule)
      } else {
        content.background(.ultraThinMaterial, in: Capsule())
      }
    }
    .environment(\.colorScheme, .dark)
  }
}

private struct LiveStreamFiguresCard: View {
  let figures: LiveStreamFigures
  @Environment(\.themePalette) private var palette

  var body: some View {
    Grid(alignment: .leading, horizontalSpacing: LiveSpace.wide, verticalSpacing: LiveSpace.tight) {
      row("Delay", figures.delayText)
      row("Picture", figures.pictureText)
      row("Bitrate", figures.bitrateText)
      row("Loaded ahead", figures.aheadText)
    }
    .liveText(.text)
    // The controls around the button write in white, whatever the theme of this card.
    .foregroundStyle(Color.primary)
    .padding(LiveSpace.regular)
    .presentationCompactAdaptation(.popover)
    .modifier(LiveTwitchSolidCard(surface: palette.elevatedSurface))
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("live.player.figures")
  }

  @ViewBuilder private func row(_ title: LocalizedStringKey, _ value: String?) -> some View {
    if let value {
      GridRow {
        Text(title).foregroundStyle(.secondary)
        Text(verbatim: value).monospacedDigit().gridColumnAlignment(.trailing)
      }
      .accessibilityElement(children: .combine)
    }
  }
}

// Glass over a moving picture would mix the words with what plays under them. Without the material, the words are no
// longer drawn for a glass that is not there.
struct LiveTwitchSolidCard: ViewModifier {
  let surface: Color

  func body(content: Content) -> some View {
    content.environment(\.backgroundMaterial, nil).presentationBackground(surface)
  }
}
