import SwiftUI
import UIKit

// Keeps the field and the message in step: a finished name of an emote becomes its picture, and the message keeps the
// name.
@MainActor
final class LiveTwitchDraftEditor: NSObject, UITextViewDelegate {
  var text: Binding<String>
  var isWriting: Binding<Bool>
  var emote: (String) -> LiveTwitchEmoteImage?
  var onSubmit: () -> Void
  var pipeline: TypeTypeImagePipeline?
  // The last message this field and its owner agreed on.
  private(set) var synced = ""
  private(set) var font = UIFont.preferredFont(forTextStyle: .body)
  private var unloadable: Set<String> = []

  init(
    text: Binding<String>, isWriting: Binding<Bool>, emote: @escaping (String) -> LiveTwitchEmoteImage?,
    onSubmit: @escaping () -> Void
  ) {
    self.text = text
    self.isWriting = isWriting
    self.emote = emote
    self.onSubmit = onSubmit
  }

  private var attributes: [NSAttributedString.Key: Any] { [.font: font, .foregroundColor: UIColor.label] }

  func write(_ draft: String, in view: UITextView) {
    font = UIFont.preferredFont(forTextStyle: .body, compatibleWith: view.traitCollection)
    view.font = font
    // Through the view and not its storage: the caret would stay at the start of a text it never saw arrive.
    view.attributedText = NSAttributedString(string: draft, attributes: attributes)
    drawEmotes(in: view)
    view.selectedRange = NSRange(location: view.textStorage.length, length: 0)
    view.typingAttributes = attributes
    synced = draft
  }

  func message(in view: UITextView) -> String {
    let storage = view.textStorage
    var pieces: [LiveTwitchDraftText.Piece] = []
    storage.enumerateAttribute(.attachment, in: NSRange(location: 0, length: storage.length)) { value, range, _ in
      if let attachment = value as? LiveTwitchEmoteAttachment {
        pieces.append(.emote(attachment.emote.name))
      } else {
        pieces.append(.text(storage.attributedSubstring(from: range).string))
      }
    }
    return LiveTwitchDraftText.message(pieces)
  }

  func textViewDidChange(_ view: UITextView) {
    // A word still being composed on a keyboard that offers candidates is not finished.
    if view.markedTextRange == nil { drawEmotes(in: view) }
    let message = message(in: view)
    synced = message
    if text.wrappedValue != message { text.wrappedValue = message }
  }

  func textView(_ view: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
    guard text == "\n" else { return true }
    onSubmit()
    return false
  }

  func textViewDidBeginEditing(_ view: UITextView) {
    if !isWriting.wrappedValue { isWriting.wrappedValue = true }
  }

  func textViewDidEndEditing(_ view: UITextView) {
    if isWriting.wrappedValue { isWriting.wrappedValue = false }
  }

  private func drawEmotes(in view: UITextView) {
    let storage = view.textStorage
    let words = LiveTwitchDraftText.emoteWords(in: storage.string) { !unloadable.contains($0) && emote($0)?.url != nil }
    guard !words.isEmpty else { return }
    var selection = view.selectedRange
    for range in words.reversed() {
      guard let emote = emote((storage.string as NSString).substring(with: range)) else { continue }
      let picture = NSMutableAttributedString(attachment: attachment(for: emote, in: view))
      picture.addAttributes(attributes, range: NSRange(location: 0, length: picture.length))
      storage.replaceCharacters(in: range, with: picture)
      if selection.location >= NSMaxRange(range) { selection.location -= range.length - 1 }
    }
    view.selectedRange = selection
    view.typingAttributes = attributes
  }

  private func attachment(for emote: LiveTwitchEmoteImage, in view: UITextView) -> LiveTwitchEmoteAttachment {
    let attachment = LiveTwitchEmoteAttachment(emote: emote, font: font)
    let pixels = attachment.bounds.height * 3 * max(view.traitCollection.displayScale, 1)
    guard let pipeline, let url = LiveImageURLResolver.resolve(emote.url) else { return attachment }
    if let picture = pipeline.cachedImage(for: url, maxPixelSize: pixels) {
      attachment.show(picture)
    } else {
      Task { [weak self, weak view] in
        let picture = await pipeline.image(for: url, maxPixelSize: pixels)
        guard let self, let view else { return }
        settle(attachment, with: picture, in: view)
      }
    }
    return attachment
  }

  // A picture that never came gives its place back to the name, which then stays written.
  private func settle(_ attachment: LiveTwitchEmoteAttachment, with picture: UIImage?, in view: UITextView) {
    let storage = view.textStorage
    var found: NSRange?
    storage.enumerateAttribute(.attachment, in: NSRange(location: 0, length: storage.length)) { value, range, stop in
      guard value as AnyObject === attachment else { return }
      found = range
      stop.pointee = true
    }
    guard let found else { return }
    if let picture {
      attachment.show(picture)
      storage.addAttribute(.attachment, value: attachment, range: found)
    } else {
      let name = attachment.emote.name
      var selection = view.selectedRange
      unloadable.insert(name)
      storage.replaceCharacters(in: found, with: NSAttributedString(string: name, attributes: attributes))
      if selection.location > found.location { selection.location += name.utf16.count - 1 }
      view.selectedRange = selection
    }
    view.invalidateIntrinsicContentSize()
  }
}
