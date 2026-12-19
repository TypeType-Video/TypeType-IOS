import Foundation

@MainActor
final class LiveSponsorBlockEditorViewModel: ObservableObject {
  enum Sending: Equatable {
    case idle, sending, sent
    case failed(String)
  }

  static let noticeKey = "typetype.sponsorblock.notice-accepted"

  @Published private(set) var segments: [LiveSponsorBlockSegment] = []
  @Published private(set) var isAvailable = false
  @Published private(set) var votes: [String: LiveSponsorBlockVote] = [:]
  @Published private(set) var voteError: String?
  @Published private(set) var sending = Sending.idle
  @Published private(set) var hasAcceptedNotice: Bool
  @Published var start = "" { didSet { edited(oldValue, start) } }
  @Published var end = "" { didSet { edited(oldValue, end) } }
  @Published var category = "" { didSet { edited(oldValue, category) } }

  let videoID: String
  let duration: TimeInterval
  var onSent: ((LiveSponsorBlockSegment) -> Void)?
  private let service: LiveSponsorBlockServiceProtocol
  private let sender: LiveSponsorBlockSending
  private let defaults: UserDefaults
  private var sent: [LiveSponsorBlockSegment] = []
  private var userID: String?

  init(
    videoID: String,
    duration: TimeInterval,
    service: LiveSponsorBlockServiceProtocol,
    sender: LiveSponsorBlockSending,
    defaults: UserDefaults = .standard
  ) {
    self.videoID = videoID
    self.duration = duration
    self.service = service
    self.sender = sender
    self.defaults = defaults
    hasAcceptedNotice = defaults.bool(forKey: Self.noticeKey)
  }

  var isHighlight: Bool { category == LiveSponsorBlockDraft.highlight }

  var draft: LiveSponsorBlockDraft? {
    LiveSponsorBlockDraft(start: start, end: end, category: category, duration: duration)
  }

  var showsTimeHelp: Bool {
    !start.isEmpty && (isHighlight || !end.isEmpty) && draft == nil
  }

  var canSend: Bool { draft != nil && !category.isEmpty && sending != .sending }

  func load(fresh: Bool = false) async {
    do {
      show(try await service.segments(videoID: videoID, fresh: fresh))
      isAvailable = true
    } catch NetworkError.statusCode(404, _, _) {
      isAvailable = false
    } catch {
      AppLogger.network.failure("Loading SponsorBlock segments", error)
    }
  }

  func acceptNotice() {
    defaults.set(true, forKey: Self.noticeKey)
    hasAcceptedNotice = true
  }

  func send() async {
    guard hasAcceptedNotice, canSend, let draft else { return }
    sending = .sending
    do {
      let segment = try await sender.submit(draft, videoID: videoID, duration: duration, userID: try await identity())
      if let segment {
        sent.append(segment)
        onSent?(segment)
      }
      start = ""
      end = ""
      category = ""
      sending = .sent
      // The instance keeps what it read for hours: asked again now, the next viewer already gets the new segment.
      await load(fresh: true)
    } catch {
      sending = .failed(error.localizedDescription)
    }
  }

  func vote(_ choice: LiveSponsorBlockVote, on segment: LiveSponsorBlockSegment) async {
    guard hasAcceptedNotice, let uuid = segment.uuid else { return }
    let before = votes[uuid]
    let next = before == choice ? LiveSponsorBlockVote.none : choice
    votes[uuid] = next
    voteError = nil
    do {
      try await sender.vote(next, uuid: uuid, videoID: videoID, userID: try await identity())
    } catch {
      votes[uuid] = before
      voteError = error.localizedDescription
    }
  }

  private func identity() async throws -> String {
    if let userID { return userID }
    let known = try await service.identity()
    userID = known
    return known
  }

  private func show(_ known: [LiveSponsorBlockSegment]) {
    let missing = sent.filter { item in !known.contains { $0.isSame(as: item) } }
    segments = (known + missing).sorted { $0.startTime < $1.startTime }
  }

  private func edited(_ old: String, _ new: String) {
    if old != new, sending != .sending { sending = .idle }
  }
}
