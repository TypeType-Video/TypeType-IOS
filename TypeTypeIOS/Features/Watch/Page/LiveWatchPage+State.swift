import SwiftUI

extension LiveWatchPage {
  var item: LiveVideoItem { video.resolving(with: controller.stream) }

  var title: String { controller.stream?.title ?? deArrowStore.branding(for: video).title }

  var descriptionText: String? {
    let full = controller.stream.map { LiveDescriptionTextFormatter.displayText($0.description, sourceURL: item.url) }
    if let full, !full.isEmpty { return full }
    return video.shortDescription
  }

  // Nothing will come: the page must not look as if it were still loading.
  var hasFailed: Bool {
    guard case .failed = controller.state else { return false }
    return controller.stream == nil
  }

  var subscriberCount: Int64? {
    if let count = controller.stream?.uploaderSubscriberCount, count >= 0 { return count }
    return channel.subscriberCount
  }

  // A page opened from the sheet would wait behind it.
  func leavePanel(_ then: () -> Void) {
    panel = nil
    then()
  }
}
