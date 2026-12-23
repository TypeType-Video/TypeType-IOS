import UIKit
import XCTest

@testable import TypeTypeIOS

final class TypeTypeImagePipelineTests: XCTestCase {
  func testAPictureKeptForAnotherSizeStandsInForTheOneToCome() async throws {
    let picture = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 20)).image { context in
      UIColor.red.setFill()
      context.fill(CGRect(x: 0, y: 0, width: 40, height: 20))
    }
    let file = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).png")
    try XCTUnwrap(picture.pngData()).write(to: file)
    defer { try? FileManager.default.removeItem(at: file) }
    let pipeline = TypeTypeImagePipeline()

    XCTAssertNil(pipeline.standIn(for: file))
    let small = await pipeline.image(for: file, maxPixelSize: 300)

    XCTAssertNotNil(small)
    XCTAssertNil(pipeline.cachedImage(for: file, maxPixelSize: 1_900))
    XCTAssertNotNil(pipeline.standIn(for: file))
  }
}
