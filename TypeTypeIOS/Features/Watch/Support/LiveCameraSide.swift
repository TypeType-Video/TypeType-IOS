import UIKit

// The system leaves the same room at both ends of a phone held sideways. Only the way the window is turned tells the
// end where the camera is, and a half turn changes nothing else.
@MainActor
final class LiveCameraSide: ObservableObject {
  @Published private(set) var leads = false
  private var observation: NSKeyValueObservation?

  func follow() {
    guard observation == nil,
      let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first
    else { return }
    observation = scene.observe(\.effectiveGeometry, options: [.initial, .new]) { [weak self] scene, _ in
      Task { @MainActor [weak self] in
        let leads = scene.effectiveGeometry.interfaceOrientation == .landscapeRight
        if self?.leads != leads { self?.leads = leads }
      }
    }
  }
}
