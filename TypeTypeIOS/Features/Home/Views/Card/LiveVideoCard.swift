import SwiftUI

// The one card for a video. Large leads a feed, row fills a list, small stands in a shelf.
struct LiveVideoCard: View {
  enum Format {
    case large
    case row
    case small
  }

  let video: LiveVideoItem
  var format: Format
  // Replaces the audience and the date: the time left, the hour it was watched.
  var note: String?
  var progress: Double?
  var isCurrent = false
  var showsDuration: Bool
  var showsChannel: Bool
  @ObservedObject var deArrowStore: LiveDeArrowStore
  let onChannel: (() -> Void)?
  let action: () -> Void
  @State var showsActions = false
  @Environment(\.liveQuickActionsMenu) var quickActionsMenu
  @Environment(\.dynamicTypeSize) var dynamicTypeSize
  @Environment(\.themePalette) var palette
  @EnvironmentObject private var watchProgress: LiveWatchProgressStore

  init(
    video: LiveVideoItem,
    format: Format = .large,
    note: String? = nil,
    progress: Double? = nil,
    isCurrent: Bool = false,
    showsDuration: Bool = true,
    showsChannel: Bool = true,
    deArrowStore: LiveDeArrowStore,
    onChannel: (() -> Void)? = nil,
    action: @escaping () -> Void
  ) {
    self.video = video
    self.format = format
    self.note = note
    self.progress = progress
    self.isCurrent = isCurrent
    self.showsDuration = showsDuration
    self.showsChannel = showsChannel
    self.deArrowStore = deArrowStore
    self.onChannel = onChannel
    self.action = action
  }

  var body: some View {
    layout {
      LiveVideoThumbnail(
        video: video,
        url: branding.thumbnailURL,
        progress: progress ?? watchProgress.displayFraction(for: video),
        isCurrent: isCurrent,
        showsDuration: showsDuration
      )
      .frame(width: isBeside ? LiveVideoCardMetrics.rowPicture : nil)
      .accessibilityHidden(true)
      HStack(alignment: .top, spacing: LiveSpace.small) {
        if format == .large { channelAvatar }
        texts
          .accessibilityElement(children: .ignore)
          .accessibilityLabel(Text(verbatim: spoken))
          .accessibilityHint("Plays this video.")
          .accessibilityAddTraits(.isButton)
          .accessibilityAction(.default, action)
          .accessibilityActions { channelAction }
          .accessibilityIdentifier("live.home.video.card.\(video.id)")
        menuButton
      }
    }
    .modifier(LiveVideoPress(video: video, showsActions: $showsActions, action: action))
    .task { await deArrowStore.prepare(video) }
    .liveSettledPrefetch(video)
  }

  // Beside a picture, very large text has room for a few letters only.
  var isBeside: Bool { format == .row && !dynamicTypeSize.isAccessibilitySize }

  private var layout: AnyLayout {
    isBeside
      ? AnyLayout(HStackLayout(alignment: .top, spacing: LiveSpace.small))
      : AnyLayout(VStackLayout(alignment: .leading, spacing: format == .large ? LiveSpace.small : LiveSpace.tight))
  }

  var branding: LiveVideoBranding { deArrowStore.branding(for: video) }

  private var spoken: String {
    [branding.title, showsChannel ? video.uploaderName : "", detail, video.isLive || video.duration <= 0 ? "" : LiveVideoMetadataFormatter.duration(video.duration)]
      .filter { !$0.isEmpty }
      .joined(separator: ", ")
  }

  var detail: String {
    if let note { return note }
    return [LiveVideoMetadataFormatter.audience(video), LiveVideoMetadataFormatter.publication(video)]
      .filter { !$0.isEmpty }
      .joined(separator: " · ")
  }
}

enum LiveVideoCardMetrics {
  static let rowPicture: CGFloat = 144
  static let smallCard: CGFloat = 216
  static let avatar: CGFloat = 36
}
