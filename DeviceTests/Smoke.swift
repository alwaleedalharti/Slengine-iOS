import CoreImage
import DraftKit
import XCTest

@testable import Slengine

final class Smoke: XCTestCase {
  func testHost() {
    XCTAssertEqual(
      Bundle.main.object(forInfoDictionaryKey: "BroadcastID") as? String,
      (Bundle.main.bundleIdentifier ?? "") + ".broadcast")
    XCTAssertNotNil(Bundle.main.builtInPlugInsURL)
  }
  func testMarker() {
    var frame = CIImage(color: .black).cropped(to: CGRect(x: 0, y: 0, width: 100, height: 10))
    for i in [0, 1, 8, 9] {
      let color: CIColor = i == 0 ? .red : i == 9 ? CIColor(red: 0, green: 1, blue: 1) : .white
      let tile = CIImage(color: color).cropped(to: CGRect(x: i * 10, y: 0, width: 10, height: 10))
      frame = tile.composited(over: frame)
    }
    XCTAssertEqual(Reader.marker(frame, context: CIContext()), 129)
  }
}
