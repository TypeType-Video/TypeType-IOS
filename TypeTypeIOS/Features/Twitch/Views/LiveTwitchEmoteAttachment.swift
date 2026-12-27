import UIKit

final class LiveTwitchEmoteAttachment: NSTextAttachment {
  let emote: LiveTwitchEmoteImage

  init(emote: LiveTwitchEmoteImage, font: UIFont) {
    self.emote = emote
    super.init(data: nil, ofType: nil)
    // With no picture at all the system draws the icon of a file.
    image = UIImage()
    bounds = CGRect(x: 0, y: font.descender, width: font.lineHeight, height: font.lineHeight)
    accessibilityLabel = emote.name
  }

  required init?(coder: NSCoder) {
    nil
  }

  func show(_ picture: UIImage) {
    let ratio = picture.size.height > 0 ? min(max(picture.size.width / picture.size.height, 0.5), 3) : 1
    image = picture
    bounds.size.width = bounds.height * ratio
  }
}

// VoiceOver reads the message as it will be sent, the emotes by their names.
final class LiveTwitchDraftTextView: UITextView {
  var message: () -> String = { "" }

  override var accessibilityValue: String? {
    get { message() }
    set {}
  }
}
