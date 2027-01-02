import SwiftUI
import XCTest
@testable import TypeTypeIOS

@MainActor
final class LiveLibraryStyleTests: XCTestCase {
  private struct Reader {
    @AppStorage var style: LiveLibraryStyle

    init(store: UserDefaults) {
      _style = AppStorage(wrappedValue: LiveLibraryStyle.standard, LiveLibraryStyle.storageKey, store: store)
    }
  }

  func testTheOverviewIsForThoseWhoNeverChose() throws {
    let name = "library-style-tests"
    let store = try XCTUnwrap(UserDefaults(suiteName: name))
    defer { store.removePersistentDomain(forName: name) }
    store.removePersistentDomain(forName: name)
    XCTAssertEqual(Reader(store: store).style, .overview)

    store.set("strip", forKey: "typetype.library.style")
    XCTAssertEqual(Reader(store: store).style, .strip)
  }
}
