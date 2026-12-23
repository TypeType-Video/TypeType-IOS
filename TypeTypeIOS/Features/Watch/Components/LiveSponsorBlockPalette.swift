import SwiftUI

enum LiveSponsorBlockPalette {
  static func color(for category: String) -> Color {
    switch category {
    case "sponsor": .systemOrange
    case "selfpromo": .systemBlue
    case "interaction": .systemPurple
    case "intro", "outro": .systemGreen
    case "music", "music_offtopic": .systemRed
    default: .systemGray
    }
  }
}
