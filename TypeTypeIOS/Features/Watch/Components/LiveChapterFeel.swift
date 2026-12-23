import SwiftUI

// The finger feels each chapter it passes, whichever bar or swipe it seeks with.
struct LiveChapterFeel<ID: Equatable>: ViewModifier {
  let chapter: ID?

  func body(content: Content) -> some View {
    content.onChange(of: chapter) { old, new in
      if old != nil, new != nil { LiveHaptics.chapter.play() }
    }
  }
}
