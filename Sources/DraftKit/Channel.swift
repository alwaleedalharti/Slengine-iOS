import Foundation

public enum Output: String, Codable, CaseIterable { case off, board, smooth30, sharpHD }
public struct Ticket: Codable {
  public let nonce: UUID, marker: Bool, created: Date
  public let output: Output, link: UUID
  public init(marker: Bool, output: Output = .off) {
    self.output = output
    link = UUID()
    self.marker = marker
    nonce = UUID()
    created = Date()
  }
}
public struct Pulse: Codable {
  public let generation: Int
  public let port: UInt16?
  public let nonce: UUID, sequence: Int, marker: Int?, orientation: UInt32, draft: Draft, at: Date,
    paused: Bool
  public init(
    ticket: Ticket, sequence: Int, marker: Int?, orientation: UInt32, draft: Draft,
    paused: Bool = false, at: Date = Date(), port: UInt16? = nil, generation: Int = 0
  ) {
    self.generation = generation
    self.port = port
    self.nonce = ticket.nonce
    self.sequence = sequence
    self.marker = marker
    self.orientation = orientation
    self.draft = draft
    self.at = at
    self.paused = paused
  }
  public func fresh(_ now: Date = Date()) -> Bool {
    !paused && (0..<3).contains(now.timeIntervalSince(at))
  }
}
public struct Channel {
  let root: URL
  public init(root: URL) throws {
    self.root = root.appendingPathComponent("SlenginePort-v1", isDirectory: true)
    try FileManager.default.createDirectory(at: self.root, withIntermediateDirectories: true)
  }
  private var path: URL { root.appendingPathComponent("ticket") }
  func file(_ t: Ticket) -> URL { root.appendingPathComponent(t.nonce.uuidString) }
  public var ticket: Ticket? {
    try? JSONDecoder().decode(Ticket.self, from: Data(contentsOf: path))
  }
  public func arm(_ t: Ticket) throws {
    if let old = ticket { clear(old) }
    try JSONEncoder().encode(t).write(to: path, options: .atomic)
  }
  public func send(_ p: Pulse) throws {
    guard let t = ticket, t.nonce == p.nonce, p.draft.picks.count == 6 else {
      throw CocoaError(.fileWriteNoPermission)
    }
    try JSONEncoder().encode(p).write(to: file(t), options: .atomic)
  }
  public func read(_ t: Ticket, after: Int) -> Pulse? {
    guard ticket?.nonce == t.nonce,
      let p = try? JSONDecoder().decode(Pulse.self, from: Data(contentsOf: file(t))),
      p.nonce == t.nonce, p.sequence > after, p.draft.picks.count == 6
    else { return nil }
    return p
  }
  public func clear(_ t: Ticket) {
    try? FileManager.default.removeItem(at: file(t))
    if ticket?.nonce == t.nonce { try? FileManager.default.removeItem(at: path) }
  }
}
public enum Marker {
  // Red guard, eight binary luma samples MSB first, cyan guard.
  public static func decode(_ samples: [[UInt8]]) -> Int? {
    guard samples.count == 10, samples.allSatisfy({ $0.count == 3 }), samples[0][0] > 180,
      samples[0][1] < 75, samples[0][2] < 75, samples[9][0] < 75, samples[9][1] > 180,
      samples[9][2] > 180
    else { return nil }
    var value = 0
    for s in samples[1...8] {
      guard s.allSatisfy({ $0 < 65 }) || s.allSatisfy({ $0 > 190 }) else { return nil }
      value = value * 2 + (s[0] > 190 ? 1 : 0)
    }
    return value
  }
}
