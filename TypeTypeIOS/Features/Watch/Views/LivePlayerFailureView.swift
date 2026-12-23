import SwiftUI
import UIKit

// The picture cannot come: the little television says why and what can be done, over the picture of the card.
struct LivePlayerFailureView: View {
  @ObservedObject var controller: LivePlayerController
  @ObservedObject var coordinator: LivePlaybackCoordinator
  let dependencies: AppDependencies
  let posterURL: URL?
  let message: String
  @State private var connectsYouTube = false
  @Environment(\.liveIsOffline) private var isOffline

  var body: some View {
    ZStack {
      LiveRemoteImage(url: posterURL).blur(radius: 30, opaque: true)
      Color.black.opacity(0.66)
      VStack(spacing: LiveSpace.small) {
        LiveLittleTelevision(state: television, size: 60)
        Text(message)
          .liveText(.strong)
          .multilineTextAlignment(.center)
          .fixedSize(horizontal: false, vertical: true)
        if let remaining = coordinator.autoplayCountdownRemaining {
          Text("Next video in \(remaining)s").liveText(.detail).monospacedDigit()
          HStack(spacing: LiveSpace.tight) {
            button("Play now", isMain: true) { coordinator.skipAutoplayCountdown() }
            button("Cancel") { coordinator.cancelAutoplayCountdown() }
          }
        } else {
          ViewThatFits(in: .horizontal) {
            HStack(spacing: LiveSpace.tight) { actions }
            VStack(spacing: LiveSpace.hair) { actions }
          }
        }
      }
      .foregroundStyle(.white)
      .dynamicTypeSize(...DynamicTypeSize.xxLarge)
      .padding(.horizontal, LiveSpace.section)
      .frame(maxWidth: 460)
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("live.player.failure")
    .sheet(isPresented: $connectsYouTube) { accounts }
  }

  // Snow when something broke, the test card when the video is simply not for this viewer.
  private var television: LiveLittleTelevision.State {
    if isOffline { return .unplugged }
    return controller.videoBlock == nil && !controller.hasEnded ? .snow : .testCard
  }

  @ViewBuilder private var actions: some View {
    let block = controller.videoBlock
    let connects = block?.needsYouTubeAccount == true && dependencies.linkedAccountsService != nil
    if connects { button("Connect YouTube", isMain: true) { connectsYouTube = true } }
    if block?.offersRetry ?? true {
      button("Try again", isMain: block?.youtubeURL == nil && !controller.hasEnded, action: controller.retry)
    }
    if let url = block?.youtubeURL {
      button("Watch on YouTube") { UIApplication.shared.open(url) }
        .accessibilityHint("Opens the video outside TypeType.")
        .accessibilityIdentifier("live.player.watch-on-youtube")
    }
  }

  private func button(_ title: LocalizedStringKey, isMain: Bool = false, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Text(title)
        .liveText(.strong)
        .foregroundStyle(isMain ? .black : .white)
        .padding(.horizontal, LiveSpace.regular)
        .frame(minHeight: 36)
        .background(.white.opacity(isMain ? 1 : 0.18), in: Capsule())
        .frame(minHeight: LiveTarget.minimum)
        .contentShape(Rectangle())
    }
    .buttonStyle(LivePressStyle())
  }

  @ViewBuilder private var accounts: some View {
    if let youtube = dependencies.youtubeSessionService, let linked = dependencies.linkedAccountsService {
      NavigationStack {
        LiveLinkedAccountsView(youtube: youtube, service: linked)
          .toolbar {
            ToolbarItem(placement: .confirmationAction) { Button("Done") { connectsYouTube = false } }
          }
      }
    }
  }
}
