import SwiftUI

private struct LiveThumbnailProgress: View {
  let fraction: Double
  @Environment(\.themePalette) private var palette

  var body: some View {
    ProgressView(value: min(fraction, 1))
      .tint(palette.accent)
      .background(.black.opacity(0.4))
  }
}

// Apply before `clipShape` so the bar follows the corners.
extension View {
  @ViewBuilder
  func liveThumbnailProgress(_ fraction: Double?) -> some View {
    if let fraction, fraction > 0 {
      overlay(alignment: .bottom) { LiveThumbnailProgress(fraction: fraction) }
    } else {
      self
    }
  }
}
