import Foundation

@MainActor
final class LiveVideoQuickActionsViewModel: ObservableObject {
  @Published private(set) var isPrepared = false
  @Published private(set) var isInWatchLater = false
  @Published private(set) var isWatched = false
  @Published private(set) var isBusy = false

  let video: LiveVideoItem
  private let library: LiveLibraryServiceProtocol
  private let history: LiveHistoryServiceProtocol
  let playlistsService: LivePlaylistsServiceProtocol
  private let contentControls: LiveContentControlsServiceProtocol
  private let hiddenVideos: LiveHiddenVideos
  private let toasts: LiveToastCenter
  private var historyItem: LiveHistoryItem?

  init(video: LiveVideoItem, dependencies: AppDependencies) {
    self.video = video
    library = dependencies.libraryService
    history = dependencies.historyService
    playlistsService = dependencies.playlistsService
    contentControls = dependencies.contentControlsService
    hiddenVideos = dependencies.hiddenVideos
    toasts = dependencies.toasts
  }

  func prepare() async {
    guard !isPrepared else { return }
    do {
      async let watchLaterRequest = library.watchLater()
      async let historyRequest = history.history(
        query: video.title,
        from: nil,
        to: nil,
        limit: 100,
        offset: 0
      )
      let result = try await (
        watchLaterRequest,
        historyRequest
      )
      isInWatchLater = result.0.contains { $0.url == video.url }
      historyItem = result.1.first { $0.url == video.url }
      isWatched = historyItem != nil
      isPrepared = true
    } catch is CancellationError {
      return
    } catch {
      presentFailure(error)
    }
  }

  func toggleWatchLater() async {
    await perform {
      if isInWatchLater {
        try await library.removeWatchLater(videoURL: video.url)
      } else {
        _ = try await library.addWatchLater(video: video)
      }
      isInWatchLater.toggle()
      presentMessage(
        isInWatchLater
          ? String(localized: "Added to Watch later")
          : String(localized: "Removed from Watch later")
      )
    }
  }

  func toggleWatched() async {
    await perform {
      if let historyItem {
        try await history.remove(id: historyItem.id)
        self.historyItem = nil
        isWatched = false
        presentMessage(String(localized: "Marked as unwatched"))
      } else {
        let item = try await history.add(
          video: video,
          progress: max(video.duration, 0)
        )
        self.historyItem = item
        isWatched = true
        presentMessage(String(localized: "Marked as watched"))
      }
    }
  }

  func blockVideo() async {
    await block(.blockedVideos, item: LiveContentControlItem(url: video.url), done: String(localized: "Video blocked"))
  }

  func blockChannel() async {
    guard !video.uploaderURL.isEmpty else { return }
    await block(
      .blockedChannels,
      item: LiveContentControlItem(
        url: video.uploaderURL,
        name: video.uploaderName,
        thumbnailURL: video.uploaderAvatarURL
      ),
      done: String(localized: "Channel blocked")
    )
  }

  // Toasts go straight to the center: hiding the card removes this view model's view before the request ends.
  func presentMessage(_ value: String) {
    toasts.show(value)
  }

  private func block(_ kind: LiveContentControlKind, item: LiveContentControlItem, done: String) async {
    guard !isBusy else { return }
    hiddenVideos.hide(kind, url: item.url)
    await perform {
      do {
        _ = try await contentControls.add(kind: kind, item: item)
        presentMessage(done)
      } catch {
        hiddenVideos.show(kind, url: item.url)
        throw error
      }
    }
  }

  private func perform(
    _ operation: () async throws -> Void
  ) async {
    guard !isBusy else { return }
    isBusy = true
    defer { isBusy = false }
    do {
      try await operation()
    } catch {
      presentFailure(error)
    }
  }

  private func presentFailure(_ error: Error) {
    toasts.show(
      (error as? LocalizedError)?.errorDescription
        ?? String(localized: "The action could not be completed."),
      tone: .failure
    )
  }
}
