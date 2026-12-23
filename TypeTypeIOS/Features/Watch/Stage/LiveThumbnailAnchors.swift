import SwiftUI
import UIKit

// Where each video's picture sits on screen, so the player can grow from the touched one and go back to it.
@MainActor
final class LiveThumbnailAnchors {
  private struct Anchor {
    weak var view: UIView?
  }

  private var anchors: [String: [Anchor]] = [:]

  func add(_ view: UIView, for videoURL: String) {
    var known = (anchors[videoURL] ?? []).filter { $0.view != nil && $0.view !== view }
    known.append(Anchor(view: view))
    anchors[videoURL] = known
    if anchors.count > 400 { anchors = anchors.filter { $0.value.contains { $0.view != nil } } }
  }

  func remove(_ view: UIView, for videoURL: String) {
    anchors[videoURL]?.removeAll { $0.view == nil || $0.view === view }
  }

  func frame(for videoURL: String) -> CGRect? {
    for anchor in (anchors[videoURL] ?? []).reversed() {
      guard let view = anchor.view, let window = view.window, view.bounds.width > 0 else { continue }
      let frame = view.convert(view.bounds, to: nil)
      if window.bounds.insetBy(dx: 0, dy: 40).intersects(frame), window.bounds.minX - 1 <= frame.minX, frame.maxX <= window.bounds.maxX + 1 { return frame }
    }
    return nil
  }
}

private struct LiveThumbnailAnchorsKey: EnvironmentKey {
  static let defaultValue: LiveThumbnailAnchors? = nil
}

extension EnvironmentValues {
  var liveThumbnailAnchors: LiveThumbnailAnchors? {
    get { self[LiveThumbnailAnchorsKey.self] }
    set { self[LiveThumbnailAnchorsKey.self] = newValue }
  }
}

extension View {
  func livePlayerAnchor(_ videoURL: String) -> some View {
    modifier(LiveThumbnailAnchorModifier(videoURL: videoURL))
  }
}

private struct LiveThumbnailAnchorModifier: ViewModifier {
  let videoURL: String
  @Environment(\.liveThumbnailAnchors) private var anchors

  func body(content: Content) -> some View {
    content.background {
      if let anchors { LiveThumbnailAnchorMark(videoURL: videoURL, anchors: anchors) }
    }
  }
}

private struct LiveThumbnailAnchorMark: UIViewRepresentable {
  let videoURL: String
  let anchors: LiveThumbnailAnchors

  func makeUIView(context: Context) -> MarkView { MarkView() }

  func updateUIView(_ view: MarkView, context: Context) {
    guard view.videoURL != videoURL else { return }
    if let old = view.videoURL { anchors.remove(view, for: old) }
    view.videoURL = videoURL
    anchors.add(view, for: videoURL)
  }

  final class MarkView: UIView {
    var videoURL: String?

    override init(frame: CGRect) {
      super.init(frame: frame)
      isUserInteractionEnabled = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }
  }
}
