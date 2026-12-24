import Foundation

extension LiveVideoItem {
  // A Twitch page is only watched: nothing of it is liked, saved or downloaded.
  var belongsToLibrary: Bool { twitchLink == nil }

  // A broadcast has no file and no end before it stops.
  var isDownloadable: Bool { belongsToLibrary && !isLive }
  var canBeMarkedWatched: Bool { !isLive }
}
