import SwiftUI

struct LiveProviderBlockNoticeView: View {
  let notice: LiveProviderBlockNotice

  var body: some View {
    VStack(spacing: LiveSpace.hair) {
      Text(verbatim: notice.title).liveText(.strong)
      Text(verbatim: notice.detail).liveText(.detail).foregroundStyle(.white.opacity(0.85))
      if let countdown = notice.countdown {
        Text("Next try in \(Text(timerInterval: countdown, countsDown: true))")
          .liveText(.detail)
          .monospacedDigit()
          .foregroundStyle(.white.opacity(0.85))
      }
    }
    .multilineTextAlignment(.center)
    .foregroundStyle(.white)
    .padding(.horizontal, LiveSpace.section)
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier("live.player.blocked")
  }
}
