import XCTest
@testable import TypeTypeIOS

final class LiveLastPlaceTests: XCTestCase {
  private var defaults = UserDefaults()
  private let suiteName = "LiveLastPlaceTests"
  private let left = Date(timeIntervalSince1970: 1_000_000)

  override func setUpWithError() throws {
    defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
    defaults.removePersistentDomain(forName: suiteName)
    LiveLastPlace(tab: .library, librarySection: .playlists, account: "one", date: left).save(in: defaults)
  }

  override func tearDown() { defaults.removePersistentDomain(forName: suiteName) }

  func testComingBackSoonFindsTheSamePage() {
    let place = LiveLastPlace.recent(for: "one", now: left.addingTimeInterval(600), in: defaults)
    XCTAssertEqual(place?.tab, .library)
    XCTAssertEqual(place?.librarySection, .playlists)
  }

  func testALaterVisitStartsOver() {
    XCTAssertNil(LiveLastPlace.recent(for: "one", now: left.addingTimeInterval(LiveLastPlace.lifetime), in: defaults))
  }

  func testAnotherAccountStartsOver() {
    XCTAssertNil(LiveLastPlace.recent(for: "two", now: left.addingTimeInterval(60), in: defaults))
  }
}
