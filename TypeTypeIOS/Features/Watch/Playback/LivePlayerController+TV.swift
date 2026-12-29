import AVFoundation
import Foundation
import MediaPlayer

extension LivePlayerController {
  var isOnTV: Bool { tvHandoff != nil }

  func handOver(to device: LiveRemoteState, service: LiveRemoteServiceProtocol, streams: LiveRemoteStreams, toasts: LiveToastCenter) {
    let place = nativePlayback.map { $0.hasStarted ? $0.player.currentTime : position } ?? position
    let start = isLiveStream || place < 1 ? nil : place
    handOver(LiveTVHandoff(url: video.url, start: start, device: device, service: service, streams: streams), toasts: toasts)
  }

  func handOver(_ handoff: LiveTVHandoff, toasts: LiveToastCenter?) {
    tvHandoff?.cancel()
    handoff.onEnd = { [weak self, weak handoff] ending, position in
      guard let self, let handoff, tvHandoff === handoff else { return }
      tvHandoff = nil
      tvHandoffChanges = nil
      if let message = ending.message { toasts?.show(message, detail: handoff.deviceName, tone: .failure) }
      comeBack(at: position, playing: ending == .takenBack)
    }
    tvHandoffChanges = handoff.objectWillChange.sink { [weak self] in self?.objectWillChange.send() }
    // Before the TV is in charge: from then on the place of the phone is an old one, and is not saved.
    flushHistory()
    tvHandoff = handoff
    freeze()
    handoff.begin()
  }

  // The lock screen and Control Center keep the last player they knew: emptied, they have nothing to start again.
  private func freeze() {
    pause()
    pictureInPicture.cancelPendingStart()
    if pictureInPicture.isEngaged { pictureInPicture.bringInline() }
    nativePlayback?.nowPlaying.deactivate()
    MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
  }

  private func comeBack(at tvPosition: TimeInterval?, playing: Bool) {
    guard !isTornDown else { return }
    if let nativePlayback, nativePlayback.hasStarted { activateNowPlaying(nativePlayback) }
    let target = tvPosition.flatMap { isLiveStream || abs($0 - position) < 1 ? nil : $0 }
    guard nativePlayback != nil || player.currentItem != nil else { return loadAgain(at: target, playing: playing) }
    if nativePlayback == nil, preparation?.isSABR == true {
      if playing || target != nil { seekSABR(to: target ?? position, autoplay: playing) }
      return
    }
    if let target { seek(to: target) }
    if playing {
      if state != .playing { togglePlayback() }
    } else if state == .loading, player.currentItem?.status == .readyToPlay {
      state = .paused
    }
  }

  private func loadAgain(at target: TimeInterval?, playing: Bool) {
    if let target { requestedStart = target }
    guard playing else { return }
    if stream != nil {
      if let target { position = target }
      restartAtCurrentPosition(autoplay: true)
    } else if case .failed = state {
      retry()
    }
  }
}
