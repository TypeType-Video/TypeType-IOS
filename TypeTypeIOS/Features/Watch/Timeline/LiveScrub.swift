import SwiftUI

// The moment under the finger while the timeline is held, and whether the chapters are open. The picture, the bar and
// the page read the same ones.
@MainActor
final class LiveScrub: ObservableObject {
  @Published private(set) var position: TimeInterval?
  @Published private(set) var isFine = false
  @Published private(set) var showsScenes = false

  var isActive: Bool { position != nil }

  func move(to position: TimeInterval, isFine: Bool = false) {
    self.position = position
    if self.isFine != isFine { self.isFine = isFine }
  }

  func end() {
    position = nil
    isFine = false
  }

  func showScenes(_ shown: Bool) {
    guard shown != showsScenes else { return }
    withAnimation(LiveMotion.natural.current) { showsScenes = shown }
  }
}
