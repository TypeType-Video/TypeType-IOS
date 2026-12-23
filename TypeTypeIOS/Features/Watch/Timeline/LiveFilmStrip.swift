import SwiftUI

// The whole video as one strip of film.
struct LiveFilmStrip: View {
  let frames: LivePlaybackPreviewFrames
  let duration: TimeInterval
  let width: CGFloat
  let height: CGFloat
  let position: TimeInterval

  var body: some View {
    if duration > 0 {
      let count = max(Int((width / (height * 16 / 9)).rounded()), 1)
      let tile = width / CGFloat(count)
      HStack(spacing: 0) {
        ForEach(0..<count, id: \.self) { index in
          if let frame = frames.frame(at: duration * (Double(index) + 0.5) / Double(count)) {
            LiveStoryboardTile(frame: frame, width: tile).frame(width: tile, height: height)
          }
        }
      }
      .frame(width: width, height: height)
      .clipShape(RoundedRectangle(cornerRadius: LiveSpace.tight, style: .continuous))
      .overlay(alignment: .leading) {
        Capsule()
          .fill(.white)
          .frame(width: 3, height: height + LiveSpace.tight)
          .shadow(radius: 2)
          .offset(x: width * LiveTimelineMath.fraction(of: position, in: duration) - 1.5)
      }
    }
  }
}

struct LiveStoryboardTile: View {
  let frame: LivePlaybackStoryboardFrame
  let width: CGFloat

  var body: some View {
    let scale = width / CGFloat(max(frame.frameWidth, 1))
    LiveRemoteImage(url: frame.url)
      .frame(
        width: CGFloat(frame.frameWidth * frame.columns) * scale, height: CGFloat(frame.frameHeight * frame.rows) * scale
      )
      .offset(
        x: -CGFloat(frame.column * frame.frameWidth) * scale, y: -CGFloat(frame.row * frame.frameHeight) * scale
      )
      .frame(width: width, height: CGFloat(frame.frameHeight) * scale, alignment: .topLeading)
      .clipped()
  }
}
