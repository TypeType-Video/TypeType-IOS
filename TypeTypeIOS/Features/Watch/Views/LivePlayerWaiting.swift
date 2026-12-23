import SwiftUI

// The picture of the card stays while the video gets ready. The little television only comes when it takes long.
struct LivePlayerWaiting: View {
  let posterURL: URL?
  let notice: LiveProviderBlockNotice?
  @State private var isLong = false

  var body: some View {
    ZStack {
      if isLong || notice != nil {
        // The letters of a card picture would show through the words.
        LiveRemoteImage(url: posterURL).blur(radius: 30, opaque: true)
        Color.black.opacity(0.5)
        VStack(spacing: LiveSpace.small) {
          LiveLittleTelevision(state: .zapping, size: 84)
          if let notice {
            LiveProviderBlockNoticeView(notice: notice)
          } else {
            Text("The video is getting ready")
              .liveText(.detail).fontWeight(.semibold)
              .foregroundStyle(.white.opacity(0.85))
          }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .transition(.opacity)
      } else {
        ProgressView().tint(.white).controlSize(.large).shadow(radius: 6)
      }
    }
    .task {
      try? await Task.sleep(for: .seconds(3))
      guard !Task.isCancelled else { return }
      withAnimation(LiveMotion.natural.current) { isLong = true }
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel("Preparing video")
  }
}
