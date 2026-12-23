import SwiftUI

struct LiveChannelView: View {
  let dependencies: AppDependencies
  @StateObject var viewModel: LiveChannelViewModel
  @State var selectedPodcast: LivePodcastItem?
  @State var isPastHeader = false

  init(channelURL: String, dependencies: AppDependencies) {
    self.dependencies = dependencies
    _viewModel = StateObject(
      wrappedValue: LiveChannelViewModel(
        channelURL: channelURL,
        channelService: dependencies.channelService,
        subscriptionsService: dependencies.subscriptionsService,
        pushNotificationsService: dependencies.pushNotificationsService,
        pushNotificationsEnabled: dependencies.pushNotificationsEnabled
      )
    )
  }

  var body: some View {
    content
      .loadsWatchProgress(viewModel.videos)
      .liveRoutes()
      .liveAlbumBar(viewModel.channel?.name ?? "", showsTitle: isPastHeader)
      .task { await viewModel.loadIfNeeded() }
      .navigationDestination(item: $selectedPodcast) { podcast in
        LivePodcastEpisodesView(podcast: podcast, dependencies: dependencies)
      }
      .alert("Subscription unavailable", isPresented: subscriptionErrorBinding) {
        Button("OK", role: .cancel) {}
      } message: {
        Text(viewModel.subscriptionError ?? "")
      }
      .accessibilityIdentifier("live.channel.screen")
  }

  private var subscriptionErrorBinding: Binding<Bool> {
    Binding(get: { viewModel.subscriptionError != nil }, set: { if !$0 { viewModel.subscriptionError = nil } })
  }
}
