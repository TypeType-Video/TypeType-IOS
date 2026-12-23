import SwiftUI

struct LiveResumeCard: View {
  let item: LiveHistoryItem
  @ObservedObject var deArrowStore: LiveDeArrowStore
  let action: () -> Void
  @State private var showsActions = false
  @Environment(\.liveQuickActionsMenu) private var menu
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  var body: some View {
    Group {
      if dynamicTypeSize.isAccessibilitySize {
        VStack(alignment: .leading, spacing: LiveSpace.small) {
          onStage(picture)
          HStack(alignment: .top) { texts }
        }
      } else {
        onStage(picture.overlay(alignment: .bottom) { caption })
      }
    }
    .modifier(LiveVideoPress(video: item.video, showsActions: $showsActions, action: action))
    .modifier(LiveMenuPresentation(isPresented: $showsActions) { menu })
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text(verbatim: [branding.title, item.channelName, item.timeLeft()].joined(separator: ", ")))
    .accessibilityHint("Plays from where you stopped.")
    .accessibilityAddTraits(.isButton)
    .accessibilityAction(.default, action)
    .accessibilityAction(named: Text("More actions")) { showsActions = true }
    .task { await deArrowStore.prepare(item.video) }
    .liveSettledPrefetch(item.video)
  }

  private var branding: LiveVideoBranding { deArrowStore.branding(for: item.video) }

  private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: LiveRadius.card, style: .continuous) }

  private var picture: some View {
    Color.clear
      .aspectRatio(16 / 9, contentMode: .fit)
      .overlay { LiveRemoteImage(url: branding.thumbnailURL) }
  }

  private func onStage(_ content: some View) -> some View {
    content
      .liveThumbnailProgress(item.progressFraction)
      .clipShape(shape)
      .livePlayerAnchor(item.url)
  }

  private var caption: some View {
    HStack(alignment: .bottom, spacing: LiveSpace.small) { texts }
      .foregroundStyle(.white)
      .padding(LiveSpace.regular)
      .padding(.top, LiveSpace.wide)
      .background { LiveCaptionShade() }
  }

  @ViewBuilder private var texts: some View {
    VStack(alignment: .leading, spacing: LiveSpace.hair) {
      Text(verbatim: branding.title).liveText(.title).lineLimit(2).multilineTextAlignment(.leading)
      Text(verbatim: item.timeLeft()).liveText(.detail).opacity(0.8)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    Image(systemName: "play.fill")
      .liveText(.title)
      .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
      .foregroundStyle(.black)
      .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
      .background(.white, in: Circle())
  }
}

// Blurs and darkens the foot of a picture, so a caption reads over any thumbnail, even one full of letters.
struct LiveCaptionShade: View {
  var body: some View {
    ZStack {
      Rectangle()
        .fill(.ultraThinMaterial)
        .environment(\.colorScheme, .dark)
        .mask { fade }
      LinearGradient(colors: [.black.opacity(0), .black.opacity(0.7)], startPoint: .top, endPoint: .bottom)
    }
  }

  private var fade: LinearGradient {
    LinearGradient(
      stops: [.init(color: .black.opacity(0), location: 0), .init(color: .black, location: 0.45)],
      startPoint: .top, endPoint: .bottom
    )
  }
}
