import SwiftUI
import XCTest
@testable import TypeTypeIOS

final class LiveTwitchDraftTextTests: XCTestCase {
  func testTheMessageIsMadeOfTheNamesOfItsEmotes() {
    XCTAssertEqual(LiveTwitchDraftText.message([.text("bonne route "), .emote("Kappa")]), "bonne route Kappa")
    XCTAssertEqual(
      LiveTwitchDraftText.message([.emote("Kappa"), .text("vite"), .emote("LUL"), .emote("LUL"), .text(" fin")]),
      "Kappa vite LUL LUL fin"
    )
    XCTAssertEqual(LiveTwitchDraftText.message([.text("Kappa ")]), "Kappa ")
    XCTAssertEqual(LiveTwitchDraftText.message([]), "")
  }

  func testOnlyAFinishedWordBecomesAnEmote() {
    let text = "bonne Kappa route Kappa"
    XCTAssertEqual(
      LiveTwitchDraftText.emoteWords(in: text) { $0 == "Kappa" }, [NSRange(location: 6, length: 5)]
    )
    XCTAssertEqual(LiveTwitchDraftText.emoteWords(in: "KappaPride ") { $0 == "Kappa" }, [])
    let beside = "\(LiveTwitchDraftText.picture)Kappa é Kappa "
    XCTAssertEqual(
      LiveTwitchDraftText.emoteWords(in: beside) { $0 == "Kappa" },
      [NSRange(location: 1, length: 5), NSRange(location: 9, length: 5)]
    )
  }
}

@MainActor
final class LiveTwitchDraftEditorTests: XCTestCase {
  private var message = ""
  private let view = UITextView()

  private func editor() -> LiveTwitchDraftEditor {
    let known = ["Kappa", "LUL"]
    let editor = LiveTwitchDraftEditor(
      text: Binding(get: { self.message }, set: { self.message = $0 }), isWriting: .constant(true),
      emote: { known.contains($0) ? LiveTwitchEmoteImage(name: $0, url: URL(string: "https://emotes.invalid/\($0)")) : nil },
      onSubmit: {}
    )
    view.delegate = editor
    return editor
  }

  private var pictures: Int {
    var count = 0
    let storage = view.textStorage
    storage.enumerateAttribute(.attachment, in: NSRange(location: 0, length: storage.length)) { value, _, _ in
      if value is LiveTwitchEmoteAttachment { count += 1 }
    }
    return count
  }

  func testAChosenEmoteIsAPictureAndTheMessageKeepsItsName() {
    let editor = editor()
    editor.write("bonne route Kappa ", in: view)
    XCTAssertEqual(pictures, 1)
    XCTAssertEqual(view.textStorage.length, "bonne route ".count + 2)
    XCTAssertEqual(editor.message(in: view), "bonne route Kappa ")
    XCTAssertEqual(editor.synced, "bonne route Kappa ")
    XCTAssertEqual(view.selectedRange.location, view.textStorage.length)
  }

  func testAWrittenNameBecomesAPictureAtTheSpaceAndOneDeletionRemovesIt() {
    let editor = editor()
    editor.write("", in: view)
    view.insertText("LUL")
    editor.textViewDidChange(view)
    XCTAssertEqual(pictures, 0)
    view.insertText(" ")
    editor.textViewDidChange(view)
    XCTAssertEqual(pictures, 1)
    view.insertText("avant")
    view.selectedRange = NSRange(location: 0, length: 0)
    view.insertText("Kappa ")
    editor.textViewDidChange(view)
    XCTAssertEqual(pictures, 2)
    XCTAssertEqual(message, "Kappa LUL avant")
    XCTAssertEqual(view.selectedRange.location, 2)
    view.selectedRange = NSRange(location: 1, length: 0)
    view.deleteBackward()
    editor.textViewDidChange(view)
    XCTAssertEqual(pictures, 1)
    XCTAssertEqual(message, " LUL avant")
  }

  func testTheReturnKeySendsInsteadOfBreakingTheLine() {
    var sent = 0
    let editor = editor()
    editor.onSubmit = { sent += 1 }
    XCTAssertFalse(editor.textView(view, shouldChangeTextIn: NSRange(location: 0, length: 0), replacementText: "\n"))
    XCTAssertTrue(editor.textView(view, shouldChangeTextIn: NSRange(location: 0, length: 0), replacementText: "a"))
    XCTAssertEqual(sent, 1)
  }
}
