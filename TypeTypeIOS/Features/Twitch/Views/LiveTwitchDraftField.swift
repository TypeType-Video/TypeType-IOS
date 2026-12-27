import SwiftUI
import UIKit

// The field of the chat. A system text field holds no picture, so this one is a text view: it grows with the message up
// to a few lines, and the return key sends.
struct LiveTwitchDraftField: UIViewRepresentable {
  @Binding var text: String
  @Binding var isWriting: Bool
  let emote: (String) -> LiveTwitchEmoteImage?
  let onSubmit: () -> Void

  static let identifier = "live.twitch.chat.field"
  private static let mostLines: CGFloat = 4

  func makeCoordinator() -> LiveTwitchDraftEditor {
    LiveTwitchDraftEditor(text: $text, isWriting: $isWriting, emote: emote, onSubmit: onSubmit)
  }

  func makeUIView(context: Context) -> LiveTwitchDraftTextView {
    let view = LiveTwitchDraftTextView()
    let editor = context.coordinator
    view.delegate = editor
    view.backgroundColor = .clear
    // A text view that scrolls has no height of its own.
    view.isScrollEnabled = false
    view.textContainer.lineFragmentPadding = 0
    view.returnKeyType = .send
    view.enablesReturnKeyAutomatically = true
    view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    view.accessibilityIdentifier = Self.identifier
    view.accessibilityLabel = String(localized: "Write in the chat")
    view.message = { [weak view, weak editor] in view.flatMap { editor?.message(in: $0) } ?? "" }
    editor.pipeline = context.environment.imagePipeline
    editor.write(text, in: view)
    return view
  }

  func updateUIView(_ view: LiveTwitchDraftTextView, context: Context) {
    let editor = context.coordinator
    editor.text = $text
    editor.isWriting = $isWriting
    editor.emote = emote
    editor.onSubmit = onSubmit
    editor.pipeline = context.environment.imagePipeline
    view.overrideUserInterfaceStyle = context.environment.colorScheme == .dark ? .dark : .light
    view.tintColor = UIColor(context.environment.themePalette.accent)
    let font = UIFont.preferredFont(forTextStyle: .body, compatibleWith: view.traitCollection)
    if text != editor.synced || font.pointSize != editor.font.pointSize { editor.write(text, in: view) }
    let inset = max((LiveTarget.minimum - editor.font.lineHeight) / 2, LiveSpace.hair)
    if view.textContainerInset.top != inset {
      view.textContainerInset = UIEdgeInsets(top: inset, left: 0, bottom: inset, right: 0)
    }
    if !isWriting, view.isFirstResponder { view.resignFirstResponder() }
  }

  func sizeThatFits(_ proposal: ProposedViewSize, uiView: LiveTwitchDraftTextView, context: Context) -> CGSize? {
    guard let width = proposal.width, width.isFinite, width > 0 else { return nil }
    let insets = uiView.textContainerInset.top + uiView.textContainerInset.bottom
    let tallest = context.coordinator.font.lineHeight * Self.mostLines + insets
    let height = uiView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude)).height
    uiView.isScrollEnabled = height > tallest
    return CGSize(width: width, height: min(height, tallest))
  }
}
