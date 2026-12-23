import SwiftUI
import UIKit

struct LiveStageShortcuts: View {
  @ObservedObject var controller: LivePlayerController
  let scrub: LiveScrub
  @EnvironmentObject private var preferences: LiveAppPreferencesStore
  let isFullscreen: Bool
  let onMinimize: () -> Void

  var body: some View {
    LiveKeyCommands(commands: commands).accessibilityHidden(true)
  }

  private var commands: [LiveKeyCommand] {
    var keys = [
      LiveKeyCommand(key: " ", title: String(localized: "Play or pause"), run: controller.togglePlayback),
      LiveKeyCommand(key: UIKeyCommand.inputEscape, title: String(localized: "Minimize player"), run: leave),
    ]
    if controller.drawsOwnPlayer {
      keys.append(LiveKeyCommand(key: "f", title: String(localized: "Full screen"), run: toggleFullscreen))
    }
    if !controller.isLiveStream, controller.duration > 0 {
      let step = preferences.preferences.playerDoubleTapSeekSeconds
      keys += [
        LiveKeyCommand(key: UIKeyCommand.inputLeftArrow, title: String(localized: "Back \(step) seconds")) { skip(-step) },
        LiveKeyCommand(key: UIKeyCommand.inputRightArrow, title: String(localized: "Forward \(step) seconds")) { skip(step) },
      ]
    }
    return keys
  }

  private func skip(_ seconds: Int) {
    controller.seek(to: controller.position + TimeInterval(seconds))
  }

  private func toggleFullscreen() {
    if isFullscreen {
      controller.exitNativeFullscreen("keyboard", byUser: true)
    } else {
      controller.enterNativeFullscreen("keyboard")
    }
  }

  private func leave() {
    if scrub.showsScenes { scrub.showScenes(false) } else if isFullscreen { toggleFullscreen() } else { onMinimize() }
  }
}
