import SwiftUI

struct LiveHistoryView: View {
  @ObservedObject var coordinator: RootCoordinator
  @ObservedObject var viewModel: LiveHistoryViewModel
  @Environment(\.horizontalSizeClass) private var sizeClass
  @State var selectedVideo: LiveVideoItem?
  @State var selectedChannelURL: String?
  @State var pendingRemoval: LiveHistoryItem?
  @State var choosesDate = false

  var body: some View {
    content
      .navigationTitle("History")
      .navigationBarTitleDisplayMode(.inline)
      .searchable(
        text: $viewModel.query,
        placement: sizeClass == .regular ? .automatic : .navigationBarDrawer(displayMode: .always),
        prompt: Text("Search your history")
      )
      .onChange(of: viewModel.query) {
        viewModel.queryDidChange()
      }
      .onChange(of: selectedVideo) { _, video in
        guard let video else { return }
        selectedVideo = nil
        coordinator.dependencies.playbackCoordinator.open(video)
      }
      .navigationDestination(item: $selectedChannelURL) { channelURL in
        LiveChannelView(
          channelURL: channelURL,
          dependencies: coordinator.dependencies
        )
      }
    .task { await viewModel.prepare() }
    .sheet(isPresented: $choosesDate) {
      LiveHistoryDateSheet { date in
        viewModel.setFilter(.date(date))
      }
    }
    .alert(
      "History",
      isPresented: errorBinding
    ) {
      Button("OK") { viewModel.dismissError() }
    } message: {
      Text(viewModel.errorMessage ?? "")
    }
    .accessibilityIdentifier("live.history.screen")
  }
}
