import SwiftUI

// The top of a playlist, like the sleeve of a record: its picture lights the page behind the title.
struct LiveAlbumHeader<Extra: View>: View {
  let title: String
  var author = ""
  var about = ""
  let cover: URL?
  let count: Int
  let seconds: Int64
  var isBusy = false
  @Binding var isPast: Bool
  let onPlay: () -> Void
  let onShuffle: () -> Void
  @ViewBuilder let extra: () -> Extra
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @Environment(\.themePalette) private var palette

  var body: some View {
    VStack(spacing: LiveSpace.regular) {
      LivePlaylistCover(url: cover, cornerRadius: LiveRadius.card)
        .frame(maxWidth: 420)
        .shadow(color: .black.opacity(0.35), radius: 24, y: 12)
        .accessibilityHidden(true)
      VStack(spacing: LiveSpace.hair) {
        Text(verbatim: title)
          .liveText(.section)
          .accessibilityAddTraits(.isHeader)
        if !author.isEmpty { Text(verbatim: author).liveText(.text).foregroundStyle(.secondary) }
        LiveListSummary(count: count, seconds: seconds).fixedSize()
        if !about.isEmpty {
          Text(verbatim: about).liveText(.text).foregroundStyle(.secondary).padding(.top, LiveSpace.hair)
        }
      }
      .multilineTextAlignment(.center)
      buttons
    }
    .frame(maxWidth: .infinity)
    .padding(.vertical, LiveSpace.tight)
    .background(alignment: .top) { light }
    .onGeometryChange(for: Bool.self) { $0.frame(in: .global).maxY < 200 } action: { isPast = $0 }
  }

  private var buttons: some View {
    let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: LiveSpace.tight)) : AnyLayout(HStackLayout(spacing: LiveSpace.tight))
    return layout {
      Button(action: onPlay) {
        Label("Play", systemImage: "play.fill").frame(maxWidth: .infinity, minHeight: LiveTarget.minimum)
          .foregroundStyle(palette.onAccent)
          .background(palette.accent, in: Capsule())
      }
      .accessibilityIdentifier("live.playlist.play")
      Button(action: onShuffle) {
        Label("Shuffle", systemImage: "shuffle").frame(maxWidth: .infinity, minHeight: LiveTarget.minimum)
          .foregroundStyle(Color.primary)
          .background(palette.groupedSurface, in: Capsule())
      }
      .accessibilityIdentifier("live.playlist.shuffle")
      extra()
    }
    .liveText(.strong)
    .buttonStyle(.plain)
    .disabled(isBusy || count == 0)
    .opacity(isBusy ? 0.6 : 1)
    .frame(maxWidth: 520)
  }

  private var light: some View {
    LiveRemoteImage(url: cover)
      .frame(height: 320)
      .blur(radius: 60, opaque: true)
      .opacity(0.45)
      .mask { LinearGradient(colors: [.black, .black.opacity(0)], startPoint: .top, endPoint: .bottom) }
      .padding(.horizontal, -LiveSpace.wide)
      .padding(.top, -160)
      .allowsHitTesting(false)
      .accessibilityHidden(true)
  }
}
