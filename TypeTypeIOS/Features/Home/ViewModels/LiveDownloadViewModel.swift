import Combine
import Foundation

@MainActor
final class LiveDownloadViewModel: ObservableObject {
  enum State: Equatable {
    case idle
    case creating
    case tracking
    case done
    case failed(String)
  }

  @Published var mode = LiveDownloadMode.video {
    didSet {
      applyModeDefaults()
      adoptExistingRecord()
    }
  }
  @Published var quality = "1080p"
  @Published var format = "mp4"
  @Published var includesSubtitles = false
  @Published var subtitleLanguage = "en"
  @Published private(set) var state = State.idle
  @Published private(set) var job: LiveDownloadJob?
  @Published private(set) var isCancelling = false
  @Published private(set) var isClearing = false
  @Published private(set) var videoQualities = LiveDownloadVideoQualities()

  let video: LiveVideoItem
  let center: LiveDownloadCenter

  var isFinishing: Bool {
    guard let job else { return false }
    let status = job.status.lowercased()
    return status == "done" || status == "completed"
      || job.progressPercent == 100
  }
  private let likeCount: Int64
  private let dislikeCount: Int64
  private(set) var recordID: String?
  private var recordsObservation: AnyCancellable?

  init(
    video: LiveVideoItem,
    center: LiveDownloadCenter,
    likeCount: Int64 = -1,
    dislikeCount: Int64 = -1
  ) {
    self.video = video
    self.likeCount = likeCount
    self.dislikeCount = dislikeCount
    self.center = center
    adoptExistingRecord()
    recordsObservation = center.$records.map { _ in () }
      .merge(with: center.$savingProgress.map { _ in () })
      .sink { [weak self] _ in
        Task { @MainActor [weak self] in
          self?.synchronize()
        }
      }
  }

  func adopt(_ stream: LivePlaybackStream) {
    videoQualities = LiveDownloadVideoQualities(stream: stream)
    if mode == .video, videoQualities.option(for: quality) == nil {
      quality = videoQualities.defaultValue
    }
  }

  func start() async {
    guard canStart else { return }
    state = .creating
    do {
      if let recordID,
        center.record(id: recordID)?.state.canRetry == true {
        try await center.retry(
          id: recordID,
          options: options,
          qualityName: qualityName
        )
      } else {
        let record = try await center.start(
          video: video,
          options: options,
          qualityName: qualityName,
          likeCount: likeCount,
          dislikeCount: dislikeCount
        )
        recordID = record.id
      }
      synchronize()
    } catch {
      state = .failed(Self.message(for: error))
    }
  }

  func cancel() async {
    guard let recordID, isWorking, !isCancelling else { return }
    isCancelling = true
    defer { isCancelling = false }
    do {
      try await center.cancel(id: recordID)
      synchronize()
    } catch {
      state = .failed(Self.message(for: error))
    }
  }

  func clear() async {
    guard let recordID, !isClearing else {
      reset()
      return
    }
    isClearing = true
    defer { isClearing = false }
    do {
      try await center.remove(id: recordID)
      reset()
    } catch {
      state = .failed(Self.message(for: error))
    }
  }

  private func synchronize() {
    guard let recordID, let record = center.record(id: recordID) else {
      return
    }
    job = record.job
    switch record.state {
    case .ready:
      state = .done
    case .failed:
      state = .failed(
        record.failureMessage?
          .trimmingCharacters(in: .whitespacesAndNewlines)
          .nilIfEmpty
          ?? String(localized: "The download failed.")
      )
    case .cancelled:
      state = .failed(String(localized: "The download was cancelled."))
    case .queued, .preparing, .downloading, .finalizing, .saving:
      state = .tracking
    }
  }

  private func adoptExistingRecord() {
    recordID = center.existingRecord(
      forVideoURL: video.url,
      mode: mode.rawValue
    ).map(\.id)

    if recordID != nil {
      synchronize()
    } else {
      reset()
    }
  }

  private func reset() {
    recordID = nil
    job = nil
    state = .idle
  }

  private func applyModeDefaults() {
    switch mode {
    case .video:
      format = "mp4"
      quality = videoQualities.defaultValue
    case .audio:
      format = "m4a"
      quality = "best"
    case .thumbnail:
      format = "jpg"
      quality = "best"
      includesSubtitles = false
    }
  }

  private static func message(for error: Error) -> String {
    (error as? LocalizedError)?.errorDescription
      ?? String(localized: "The download service is unavailable.")
  }

}

private extension String {
  var nilIfEmpty: String? {
    isEmpty ? nil : self
  }
}
