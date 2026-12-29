extension LiveHomeViewModel {
  enum State: Equatable {
    case idle
    case loading
    case loaded
    case empty
    case failed(String)
  }

  func loadIfNeeded() async {
    guard state == .idle else { return }
    await reload()
  }

  // The server leaves music out of the feed: only a new feed shows the choice.
  func follow(_ settings: LiveSettings) async {
    guard state != .idle, settings.hideMusicOnHome != hidesMusic else { return }
    await reload()
  }
}
