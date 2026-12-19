import Foundation

extension AppDependencies {
  // The instance keeps one identity per account and refuses it to guests.
  var accountSponsorBlockService: LiveSponsorBlockServiceProtocol? {
    guard let serverID = serverStore.selectedServerID(),
      let session = sessionStore.session(forServerID: serverID),
      !session.userID.hasPrefix("guest:")
    else { return nil }
    return sponsorBlockService
  }

  @MainActor
  func sponsorBlockEditor(for controller: LivePlayerController) -> LiveSponsorBlockEditorViewModel? {
    guard let service = accountSponsorBlockService, let sender = LiveSponsorBlockSender(),
      let stream = controller.stream, !stream.isLive, !controller.isOfflineContent,
      LiveChannelRequestURLBuilder.isYouTube(controller.video.url)
    else { return nil }
    let editor = LiveSponsorBlockEditorViewModel(
      videoID: stream.id,
      duration: TimeInterval(stream.duration),
      service: service,
      sender: sender
    )
    editor.onSent = { [weak controller] in controller?.addSponsorSegment($0) }
    return editor
  }
}
