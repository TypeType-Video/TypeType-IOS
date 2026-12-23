import Foundation

// The moment under the finger while the timeline is held. The picture, the bar and the page read the same one.
@MainActor
final class LiveScrub: ObservableObject {
  @Published private(set) var position: TimeInterval?
  @Published private(set) var isFine = false

  var isActive: Bool { position != nil }

  func move(to position: TimeInterval, isFine: Bool = false) {
    self.position = position
    if self.isFine != isFine { self.isFine = isFine }
  }

  func end() {
    position = nil
    isFine = false
  }
}
