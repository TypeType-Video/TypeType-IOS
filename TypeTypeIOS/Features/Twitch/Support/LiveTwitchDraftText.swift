import Foundation

// A message being written: words, and emotes shown as pictures. What is sent is made of their names.
enum LiveTwitchDraftText {
  enum Piece: Equatable {
    case text(String)
    case emote(String)
  }

  // Stands for a picture in the text of a field.
  static let picture: Character = "\u{FFFC}"

  // A picture touching a word would glue two names into one that is no emote: a space goes where none was written.
  static func message(_ pieces: [Piece]) -> String {
    var message = ""
    var endsWithEmote = false
    for piece in pieces {
      switch piece {
      case let .text(text):
        let text = text.filter { $0 != picture }
        guard let first = text.first else { continue }
        if endsWithEmote, !first.isWhitespace { message += " " }
        message += text
        endsWithEmote = false
      case let .emote(name):
        if let last = message.last, !last.isWhitespace { message += " " }
        message += name
        endsWithEmote = true
      }
    }
    return message
  }

  // The words that name an emote once the writer is done with them: a space follows.
  static func emoteWords(in text: String, isEmote: (String) -> Bool) -> [NSRange] {
    var ranges: [NSRange] = []
    var start: String.Index?
    for index in text.indices {
      let character = text[index]
      if character.isWhitespace || character == picture {
        if let start, character.isWhitespace, isEmote(String(text[start..<index])) {
          ranges.append(NSRange(start..<index, in: text))
        }
        start = nil
      } else if start == nil {
        start = index
      }
    }
    return ranges
  }
}
