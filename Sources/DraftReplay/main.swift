import DraftKit
import Foundation

struct Scenario: Decodable {
  let map: String, redFirst: Bool, bans: [String], picks: [String]
}
enum Failure: Error { case arguments, unknownMap, illegalTurn }
func run() throws {
  let args = CommandLine.arguments
  guard args.count == 3 else { throw Failure.arguments }
  let data = try Data(contentsOf: URL(fileURLWithPath: args[1]))
  let library = try Library.load(data)
  if args[2] == "--patterns" {
    let matcher = try Patterns(data: data, library: library)
    let tables = try JSONSerialization.jsonObject(with: data) as! [String: Any]
    for name in ["live-standard", "sle-ref"] {
      let table = tables[name] as! [String: Any]
      for key in ["p", name == "sle-ref" ? "pb" : "b"] {
        let rows = table[key] as! [[String: Any]]
        var equal = 0
        var abstained = 0
        var other = 0
        for row in rows {
          let v: [Float]
          if let values = row["v"] as? [NSNumber] {
            v = values.map { $0.floatValue }
          } else {
            v = Data(base64Encoded: row["v"] as! String)!.map { Float(Int8(bitPattern: $0)) }
          }
          let norm = sqrt(v.reduce(Float(0)) { $0 + $1 * $1 })
          let id = row["k"] as! String
          if let predicted = matcher.match(v.map { $0 / norm }, ban: key != "p") {
            if predicted == (library.aliases[id] ?? id) { equal += 1 } else { other += 1 }
          } else {
            abstained += 1
          }
        }
        print(name, key, "identity", equal, "abstain", abstained, "other", other)
      }
    }
    return
  }
  let input = try JSONDecoder().decode(
    Scenario.self, from: Data(contentsOf: URL(fileURLWithPath: args[2])))
  var draft = Draft()
  guard let map = library.mapKey(input.map) else { throw Failure.unknownMap }
  draft.map = map
  draft.redFirst = input.redFirst
  for name in input.bans {
    guard draft.banning, let hero = library.heroKey(name), !draft.used.contains(hero) else {
      throw Failure.illegalTurn
    }
    draft.place(hero)
  }
  draft.banning = false
  for name in input.picks {
    guard let slot = draft.next, let hero = library.heroKey(name), !draft.used.contains(hero) else {
      throw Failure.illegalTurn
    }
    let estimate = library.suggestions(
      draft, profile: Profile(), mine: -1, power: false, favorites: false
    ).prefix(3).map { $0.hero.id }
    print(slot < 3 ? "Blue" : "Red", slot % 3 + 1, hero, "local alternatives before pick", estimate)
    draft.place(hero)
  }
  let encoder = JSONEncoder()
  encoder.outputFormatting = [.sortedKeys]
  print(String(decoding: try encoder.encode(draft), as: UTF8.self))
}
do { try run() } catch {
  print("Invalid input. Use DraftReplay Slengine.json scenario.json or --patterns")
  exit(1)
}
