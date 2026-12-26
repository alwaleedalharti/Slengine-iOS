import Foundation

public struct Patterns {
  private struct Pack: Decodable {
    struct Row<T: Decodable>: Decodable { let k: String, v: T }
    struct Standard: Decodable { let p, b: [Row<[Float]>] }
    struct Ref: Decodable { let p, pb: [Row<Data>] }
    let standard: Standard, ref: Ref
    enum CodingKeys: String, CodingKey {
      case standard = "live-standard"
      case ref = "sle-ref"
    }
  }
  private typealias Rows = [(String, [Float])]
  private var picks = Rows(), bans = Rows(), alt = Rows(), altBan = Rows()
  public init(data: Data, library: Library) throws {
    let p = try JSONDecoder().decode(Pack.self, from: data)
    func key(_ s: String) -> String { library.aliases[s] ?? s }
    func standard(_ rows: [Pack.Row<[Float]>]) -> Rows {
      rows.compactMap { row in
        guard row.v.count == 300, let v = Self.unit(row.v) else { return nil }
        return (key(row.k), v)
      }
    }
    func ref(_ rows: [Pack.Row<Data>]) -> Rows {
      rows.filter { $0.v.count == 300 }.map {
        (key($0.k), $0.v.map { Float(Int8(bitPattern: $0)) / 127 })
      }
    }
    picks = standard(p.standard.p)
    bans = standard(p.standard.b)
    alt = ref(p.ref.p)
    altBan = ref(p.ref.pb)
    if picks.isEmpty || bans.isEmpty || alt.isEmpty || altBan.isEmpty {
      throw CocoaError(.fileReadCorruptFile)
    }
  }
  static func unit(_ v: [Float]) -> [Float]? {
    let length = sqrt(v.reduce(Float(0)) { $0 + $1 * $1 })
    return length > 0 && length.isFinite ? v.map { $0 / length } : nil
  }
  public static func feature(_ rgb: [UInt8], width: Int, height: Int) -> [Float]? {
    guard width >= 10, height >= 10, width < 10000, height < 10000, rgb.count == width * height * 3
    else { return nil }
    var sums = [Float](repeating: 0, count: 300)
    var counts = [Float](repeating: 0, count: 100)
    let step = max(1, width / 60)
    for y in stride(from: 0, to: height, by: step) {
      for x in stride(from: 0, to: width, by: step) {
        let b = y * 10 / height * 10 + x * 10 / width
        counts[b] += 1
        for c in 0..<3 { sums[b * 3 + c] += Float(rgb[(y * width + x) * 3 + c]) }
      }
    }
    for i in sums.indices { sums[i] /= max(1, counts[i / 3]) }
    let mean = sums.reduce(0, +) / 300
    return unit(sums.map { $0 - mean })
  }
  public func match(_ vector: [Float], ban: Bool) -> String? {
    guard vector.count == 300 else { return nil }
    func best(_ rows: Rows, _ threshold: Float, _ gap: Float) -> String? {
      var scores = [String: Float]()
      for (key, row) in rows {
        var dot: Float = 0
        for i in 0..<300 { dot += row[i] * vector[i] }
        scores[key] = max(scores[key] ?? -2, dot)
      }
      guard let winner = scores.max(by: { $0.value < $1.value }), winner.value >= threshold,
        winner.value - (scores.filter { $0.key != winner.key }.values.max() ?? -2) >= gap
      else { return nil }
      return winner.key
    }
    return best(ban ? bans : picks, 0.84, 0.08) ?? best(ban ? altBan : alt, 0.86, 0.10)
  }
}
