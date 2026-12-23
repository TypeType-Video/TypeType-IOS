import XCTest
@testable import TypeTypeIOS

final class LiveLightMeanTests: XCTestCase {
  func testAVividPointOutweighsManyDullOnes() {
    var mean = LiveLightMean()
    for _ in 0..<10 { mean.add(LiveLightColor(red: 0.5, green: 0.5, blue: 0.5)) }
    mean.add(LiveLightColor(red: 0, green: 0, blue: 1))
    XCTAssertGreaterThan(mean.color.blue, 0.8)
    XCTAssertLessThan(mean.color.red, 0.2)
  }

  func testNoPointGivesNoLight() {
    XCTAssertEqual(LiveLightMean().color, LiveLightColor(red: 0, green: 0, blue: 0))
  }

  func testVideoRangeWhiteAndBlack() {
    XCTAssertEqual(LiveLightSampler.rgb(y: 16, cb: 128, cr: 128), LiveLightColor(red: 0, green: 0, blue: 0))
    XCTAssertEqual(LiveLightSampler.rgb(y: 235, cb: 128, cr: 128).green, 1, accuracy: 0.01)
  }
}
