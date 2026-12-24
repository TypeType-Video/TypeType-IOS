import SwiftUI

enum LiveWatchPanel: String, Identifiable {
  case description
  case comments

  var id: String { rawValue }
}

// The description and the comments are pulled up under the picture, which stays in sight and under control.
struct LiveWatchPanels: ViewModifier {
  let page: LiveWatchPage
  @ObservedObject private var coordinator: LivePlaybackCoordinator
  private let router: LiveLinkRouter

  init(page: LiveWatchPage) {
    self.page = page
    coordinator = page.dependencies.playbackCoordinator
    router = page.dependencies.linkRouter
  }

  func body(content: Content) -> some View {
    content
      .sheet(item: page.$panel) { panel in
        LiveWatchPanelSheet(title: panel == .comments ? "Comments" : "Description", height: height) {
          switch panel {
          case .description:
            LiveWatchDescription(
              video: page.item,
              title: page.title,
              text: page.descriptionText,
              dislikeCount: page.controller.stream?.dislikeCount ?? -1,
              onSeekTimestamp: page.controller.seek,
              onOpenURL: { url in router.open(url) { page.panel = nil } }
            )
          case .comments:
            page.commentList
          }
        }
      }
      .onChange(of: coordinator.presentation) { _, shown in
        if shown != .expanded { page.panel = nil }
      }
      .onChange(of: page.geometry.sideColumn > 0) { _, wide in
        // The wide page shows the comments itself.
        if wide, page.panel == .comments { page.panel = nil }
      }
      .onChange(of: page.controller.isPresentingFullscreen) { _, full in
        if full { page.panel = nil }
      }
  }

  private var height: CGFloat {
    max(page.geometry.size.height - page.geometry.pageVideo.maxY - page.geometry.bottom - LiveSpace.tight, 320)
  }
}

private struct LiveWatchPanelSheet<Content: View>: View {
  let title: LocalizedStringKey
  let height: CGFloat
  @ViewBuilder let content: Content
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    ScrollView {
      content
        .padding(.horizontal, LiveSpace.regular)
        .padding(.bottom, LiveSpace.wide)
    }
    .safeAreaInset(edge: .top, spacing: 0) {
      HStack {
        Text(title).livePageSectionTitle()
        Spacer()
        Button { dismiss() } label: {
          Image(systemName: "xmark")
            .liveText(.strong)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .foregroundStyle(.secondary)
            .frame(width: 30, height: 30)
            .background(.quaternary, in: Circle())
            .frame(width: LiveTarget.minimum, height: LiveTarget.minimum)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Close")
      }
      .padding(.leading, LiveSpace.regular)
      .padding(.trailing, LiveSpace.tight)
      .padding(.top, LiveSpace.regular)
      .padding(.bottom, LiveSpace.hair)
      .background { LiveSheetHeaderFill() }
    }
    .presentationDetents([.height(height)])
    .presentationDragIndicator(.visible)
    .presentationBackgroundInteraction(.enabled)
    .presentationBackground { LiveSheetHeaderFill() }
    .presentationContentInteraction(.scrolls)
  }
}

private struct LiveSheetHeaderFill: View {
  @Environment(\.themePalette) private var palette

  var body: some View { palette.surface }
}
