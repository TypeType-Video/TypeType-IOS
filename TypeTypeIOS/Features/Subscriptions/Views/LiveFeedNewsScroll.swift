import SwiftUI

// The feed keeps its place while newer videos wait behind a button at its top.
struct LiveFeedNewsScroll<Content: View>: View {
  @ObservedObject var viewModel: LiveSubscriptionsViewModel
  @ObservedObject var hidden: LiveHiddenVideos
  @ViewBuilder let content: Content
  @Environment(\.scenePhase) private var scenePhase

  private static var top: String { "live.subscriptions.top" }

  private var title: String? {
    let count = hidden.visible(viewModel.visibleNews, in: .subscriptions).count
    return count > 0 ? viewModel.news?.title(count: count) : nil
  }

  var body: some View {
    ScrollViewReader { proxy in
      ScrollView {
        content
          .id(Self.top)
          .onGeometryChange(for: Bool.self) { $0.frame(in: .scrollView(axis: .vertical)).minY >= -LiveSpace.tight } action: {
            viewModel.isAtTop = $0
          }
      }
      .accessibilityIdentifier("live.subscriptions.videos")
      .overlay(alignment: .top) {
        LiveNewVideosNotice(title: title, identifier: "live.subscriptions.news") {
          viewModel.showNews()
          withAnimation(LiveMotion.ample.current) { proxy.scrollTo(Self.top, anchor: .top) }
        }
      }
    }
    .task(id: scenePhase) {
      if scenePhase == .active { await viewModel.watchForNews() }
    }
  }
}
