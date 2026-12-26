import XCTest

@testable import DraftKit

final class Flow: XCTestCase {
  func testSnakeAndCorrection() {
    var d = Draft()
    d.redFirst = true
    XCTAssertEqual(d.order, [3, 0, 1, 4, 5, 2])
    d.banning = false
    for n in 0..<6 { d.place(String(n)) }
    XCTAssertEqual(d.picks, ["1", "2", "5", "0", "3", "4"])
    XCTAssertNil(d.next)
    d.place("A", at: 0)
    d.place("A", at: 1)
    XCTAssertEqual(d.picks[1], "2")
  }
  func testBanLimitAndReset() {
    var d = Draft()
    d.map = "M"
    d.locked = true
    for _ in 1...4 { d.place("X") }
    for i in 1...5 { d.place(String(i)) }
    XCTAssertEqual(d.bans.count, 6)
    XCTAssertFalse(d.banning)
    d.place("X")
    XCTAssertEqual(d.next, 0)
    d.reset()
    XCTAssertEqual(d.map, "M")
    XCTAssertTrue(d.used.isEmpty)
    d.locked = false
    d.reset()
    XCTAssertEqual(d.map, "")
  }
  func testRepeatedPartialAndMapChange() {
    var stable = Stable()
    var d = Draft()
    d.map = "a"
    d.place("X", at: 4)
    stable.feed(d)
    XCTAssertTrue(stable.draft.used.isEmpty)
    stable.feed(d)
    stable.feed(d)
    XCTAssertEqual(stable.draft.picks[4], "X")
    XCTAssertEqual(stable.draft.next, 0)
    d.reset()
    d.map = "b"
    stable.feed(d)
    stable.feed(d)
    XCTAssertTrue(stable.draft.used.isEmpty)
  }
  func testAutomaticReset() {
    var d = Draft()
    var stable = Stable()
    for i in 0..<6 { d.place(String(i), at: i) }
    stable.feed(d)
    stable.feed(d)
    XCTAssertNil(stable.draft.next)
    for _ in 0..<8 { stable.feed(Draft()) }
    d.reset()
    d.place("B", at: 0)
    stable.feed(d)
    stable.feed(d)
    XCTAssertEqual(stable.generation, 1)
    XCTAssertEqual(stable.draft.used, ["B"])
  }
  func testChannel() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: root) }
    let a = try Channel(root: root)
    let b = try Channel(root: root)
    let t = Ticket(marker: true)
    try a.arm(t)
    let p = Pulse(ticket: t, sequence: 1, marker: 23, orientation: 3, draft: Draft())
    try b.send(p)
    XCTAssertEqual(a.read(t, after: 0)?.marker, 23)
    XCTAssertNil(a.read(t, after: 1))
    XCTAssertFalse(p.fresh(p.at.addingTimeInterval(3)))
    XCTAssertFalse(
      Pulse(ticket: t, sequence: 2, marker: nil, orientation: 1, draft: Draft(), paused: true)
        .fresh())
    let new = Ticket(marker: true)
    try a.arm(new)
    XCTAssertThrowsError(try b.send(p))
    b.clear(t)
    XCTAssertEqual(a.ticket?.nonce, new.nonce)
    a.clear(new)
    XCTAssertNil(b.ticket)
  }
  func testMarkers() {
    for n in 0...255 {
      var s: [[UInt8]] = [[255, 0, 0]]
      for i in (0...7).reversed() {
        s.append(Array(repeating: (n >> i) & 1 == 1 ? 255 : 0, count: 3))
      }
      s.append([0, 255, 255])
      XCTAssertEqual(Marker.decode(s), n)
      s[4] = [100, 100, 100]
      XCTAssertNil(Marker.decode(s))
    }
  }
  func testImage() {
    XCTAssertNil(Patterns.feature([0], width: 10, height: 10))
    XCTAssertNil(Patterns.feature(Array(repeating: 8, count: 300), width: 10, height: 10))
    let f = Patterns.feature((0..<300).map { UInt8($0 % 255) }, width: 10, height: 10)!
    XCTAssertEqual(f.reduce(0) { $0 + $1 * $1 }, 1, accuracy: 0.0001)
    XCTAssertThrowsError(try Library.load(Data()))
  }
  func testOffline() throws {
    let json =
      #"{"heroes":[{"id":"AA","name":"Aa","role":"Tank","number":1},{"id":"BB","name":"Bb","role":"AntiTank","number":2}],"aliases":{"B":"BB"},"maps":[{"id":"M","name":"M","mode":"HEIST"}],"sprachen":{"ar":{"Map":"الخريطة"}}}"#
    let l = try Library.load(Data(json.utf8))
    var p = Profile()
    var d = Draft()
    d.map = "M"
    d.banning = false
    func list() -> [String] {
      l.suggestions(d, profile: p, mine: 0, power: true, favorites: true).map { $0.hero.id }
    }
    XCTAssertTrue(list().isEmpty)
    p.power = ["AA", "BB"]
    p.favorites = ["AA"]
    XCTAssertEqual(list(), ["AA"])
    d.place("AA")
    XCTAssertEqual(list(), ["BB"])
    XCTAssertEqual(l.heroKey("B"), "BB")
    XCTAssertNil(l.heroKey("A"))
    XCTAssertEqual(l.t("Map", "ar"), "الخريطة")
    XCTAssertEqual(l.t("missing", "ar"), "missing")
  }
  func testReferencePack() throws {
    guard let url = ProcessInfo.processInfo.environment["PACK"] else {
      throw XCTSkip("Private pack absent")
    }
    let data = try Data(contentsOf: URL(fileURLWithPath: url))
    let l = try Library.load(data)
    let p = try Patterns(data: data, library: l)
    XCTAssertEqual(l.heroes.count, 111)
    XCTAssertEqual(l.maps.count, 32)
    XCTAssertEqual(l.sprachen["ar"]?.count, 415)
    XCTAssertEqual(l.heroKey("DYNA"), "DYNAMIKE")
    XCTAssertEqual(l.mapKey("Hard Rock Mine"), "HARDROCKMINE")
    let root = try JSONSerialization.jsonObject(with: data) as! [String: Any]
    let live = root["live-standard"] as! [String: Any]
    for key in ["p", "b"] {
      let row = (live[key] as! [[String: Any]])[0]
      let v = Patterns.unit((row["v"] as! [NSNumber]).map { $0.floatValue })!
      XCTAssertEqual(p.match(v, ban: key == "b"), row["k"] as? String)
    }
    XCTAssertNil(p.match(Array(repeating: 0, count: 300), ban: false))
  }
}
