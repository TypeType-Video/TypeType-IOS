import UIKit
import XCTest
@testable import TypeTypeIOS

final class LiveAmbientGlowTests: XCTestCase {
  func testTheGlowIsTinyWhateverThePoster() throws {
    let glow = try XCTUnwrap(LiveAmbientGlow.draw(poster(width: 1_280, height: 720)))
    XCTAssertEqual(glow.size, LiveAmbientGlow.size)
  }

  func testTheGlowKeepsThePosterColourAndFadesDownwards() throws {
    let glow = try XCTUnwrap(LiveAmbientGlow.draw(poster(width: 320, height: 180)))
    let top = try pixel(of: glow, row: 20), bottom = try pixel(of: glow, row: 59)
    XCTAssertGreaterThan(top.alpha, 200)
    XCTAssertGreaterThan(top.red, top.blue)
    XCTAssertLessThan(bottom.alpha, 20)
  }

  private func poster(width: CGFloat, height: CGFloat) -> UIImage {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    return UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { context in
      UIColor.orange.setFill()
      context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    }
  }

  private func pixel(of image: UIImage, row: Int) throws -> (red: UInt8, blue: UInt8, alpha: UInt8) {
    let picture = try XCTUnwrap(image.cgImage)
    let data = try XCTUnwrap(picture.dataProvider?.data as Data?)
    let start = row * picture.bytesPerRow + 32 * 4
    return (data[start], data[start + 2], data[start + 3])
  }
}
