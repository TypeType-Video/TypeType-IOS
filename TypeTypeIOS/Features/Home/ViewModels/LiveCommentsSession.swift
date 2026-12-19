import Foundation

// Outlives the comments view: going to another tab and back keeps the threads, the search and the pages already read.
@MainActor
final class LiveCommentsSession: ObservableObject {
  let videoURL: String
  let animatesGIFs: Bool
  let comments: LiveCommentsViewModel
  let threads: LiveCommentThreads
  let search: LiveCommentSearchViewModel
  let voice: LiveCommentVoicePlayer

  init(videoURL: String, dependencies: AppDependencies) {
    self.videoURL = videoURL
    animatesGIFs = dependencies.appPreferences.preferences.commentsAnimateGIFs
    let service = dependencies.commentsService
    comments = LiveCommentsViewModel(
      videoURL: videoURL, commentsService: service, settingsService: dependencies.settingsService
    )
    threads = LiveCommentThreads(videoURL: videoURL, service: service)
    search = LiveCommentSearchViewModel(videoURL: videoURL, service: service)
    voice = LiveCommentVoicePlayer(service: service)
  }
}
