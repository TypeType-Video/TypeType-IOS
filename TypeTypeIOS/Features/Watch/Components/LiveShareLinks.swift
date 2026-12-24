import SwiftUI

// The two links of a video, for a system menu.
struct LiveShareLinks: View {
  let typeTypeURL: URL?
  let originalURL: URL?
  let onChoose: (URL) -> Void

  var body: some View {
    if let typeTypeURL {
      Button("TypeType link", systemImage: "play.tv") { onChoose(typeTypeURL) }
    }
    if let originalURL {
      Button("Original link", systemImage: "link") { onChoose(originalURL) }
    }
  }
}
