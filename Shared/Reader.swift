import CoreImage
import DraftKit
import Foundation
import Vision

enum Files {
  static var group: URL? {
    #if SOLO
      return nil
    #else
      guard let id = Bundle.main.object(forInfoDictionaryKey: "SharedGroup") as? String, !id.isEmpty
      else { return nil }
      return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id)
    #endif
  }
  static var channel: Channel? {
    guard let group else { return nil }
    return try? Channel(root: group)
  }
  static var pack: URL {
    (group ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0])
      .appendingPathComponent("SlenginePort-catalog.json")
  }
  static func load() -> Reader? { try? Reader(data: Data(contentsOf: pack)) }
}

final class Reader {
  let library: Library
  private let patterns: Patterns
  private let context = CIContext(options: [.cacheIntermediates: false])
  init(data: Data) throws {
    library = try Library.load(data)
    patterns = try Patterns(data: data, library: library)
  }
  static func marker(_ image: CIImage, context: CIContext) -> Int? {
    let e = image.extent
    var samples = [[UInt8]]()
    for i in 0..<10 {
      let x = e.minX + (CGFloat(i) + 0.5) * e.width / 10
      var pixel = [UInt8](repeating: 0, count: 4)
      context.render(
        image, toBitmap: &pixel, rowBytes: 4,
        bounds: CGRect(x: floor(x), y: floor(e.midY), width: 1, height: 1), format: .RGBA8,
        colorSpace: CGColorSpaceCreateDeviceRGB())
      samples.append(Array(pixel.prefix(3)))
    }
    return Marker.decode(samples)
  }
  func scan(_ frame: CIImage, ocr: Bool = true) -> Draft {
    let e = frame.extent
    var d = Draft()
    guard e.width >= 500, e.height >= 300 else { return d }
    func crop(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CIImage {
      let rect = CGRect(
        x: e.minX + x * e.width / 2000, y: e.maxY - (y + h) * e.height / 1397,
        width: w * e.width / 2000, height: h * e.height / 1397
      ).integral
      return frame.cropped(to: rect).transformed(
        by: CGAffineTransform(translationX: -rect.minX, y: -rect.minY))
    }
    func recognize(_ image: CIImage, ban: Bool) -> String? {
      let size = image.extent.size
      let small = image.transformed(
        by: CGAffineTransform(scaleX: 60 / size.width, y: 60 / size.height))
      var bytes = [UInt8](repeating: 0, count: 60 * 60 * 4)
      context.render(
        small, toBitmap: &bytes, rowBytes: 240, bounds: CGRect(x: 0, y: 0, width: 60, height: 60),
        format: .RGBA8, colorSpace: CGColorSpaceCreateDeviceRGB())
      var rgb = [UInt8]()
      var covered = 0
      for y in (0..<60).reversed() {
        for x in 0..<60 {
          let i = (y * 60 + x) * 4
          if bytes[i] > 215 && bytes[i + 1] < 45 && bytes[i + 2] > 215 { covered += 1 }
          rgb.append(contentsOf: bytes[i...i + 2])
        }
      }
      guard covered < 18, let v = Patterns.feature(rgb, width: 60, height: 60),
        let id = patterns.match(v, ban: ban)
      else { return nil }
      return library.heroKey(id)
    }
    for i in 0..<6 {
      let j = i % 3
      let y: CGFloat = [130, 344, 557][j]
      let left: CGFloat = [71, 276, 492][j]
      let right: CGFloat = [246, 464, 667][j]
      let pick = i < 3 ? crop(16, y + 26, 208, 167) : crop(left + 6, 853, right - left - 12, 146)
      let ban =
        i < 3
        ? crop([625, 613, 600][j], y + 42, 120, 93) : crop([101, 315, 528][j], 995, 110, 105)
      if let id = recognize(pick, ban: false) { d.place(id, at: i) }
      if let id = recognize(ban, ban: true), !d.used.contains(id) { d.bans.append(id) }
    }
    if ocr {
      let request = VNRecognizeTextRequest()
      request.recognitionLevel = .fast
      request.usesLanguageCorrection = false
      request.customWords = library.maps.map(\.name)
      let title = crop(908, 20, 422, 98)
      try? VNImageRequestHandler(ciImage: title, options: [:]).perform([request])
      for item in request.results ?? [] {
        if let word = item.topCandidates(1).first, word.confidence > 0.5,
          let key = library.mapKey(word.string)
        {
          d.map = key
          break
        }
      }
    }
    return d
  }
}
