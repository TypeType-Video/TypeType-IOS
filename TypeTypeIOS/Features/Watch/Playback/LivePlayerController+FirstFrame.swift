import Foundation

extension LivePlayerController {
  // Only once it has started does a wait mean a seek or a stall, with controls to keep on the picture.
  var hasStartedPlaying: Bool { nativePlayback?.hasStarted ?? extrasReleased }

  func afterFirstFrame(_ job: @escaping () -> Void) {
    if extrasReleased {
      job()
    } else {
      firstFrameJobs.append(job)
    }
  }

  func releaseExtrasIfStarted() {
    guard !extrasReleased else { return }
    switch state {
    case .idle, .loading:
      return
    case .ready, .playing, .paused, .failed:
      break
    }
    extrasReleased = true
    let jobs = firstFrameJobs
    firstFrameJobs = []
    jobs.forEach { $0() }
  }
}
