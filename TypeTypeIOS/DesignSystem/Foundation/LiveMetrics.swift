import CoreGraphics

// Everything sits on a 4-point grid.
enum LiveSpace {
  static let hair: CGFloat = 4
  static let tight: CGFloat = 8
  static let small: CGFloat = 12
  static let regular: CGFloat = 16
  static let wide: CGFloat = 24
  static let section: CGFloat = 32
}

enum LiveRadius {
  static let thumbnail: CGFloat = 12
  static let card: CGFloat = 20
  static let sheet: CGFloat = 28

  // Two corners look parallel only when the inner one loses the space between them.
  static func inside(_ outer: CGFloat, inset: CGFloat) -> CGFloat {
    max(outer - inset, LiveSpace.hair)
  }
}

enum LiveTarget {
  static let minimum: CGFloat = 44
}
