import Foundation

public struct Hero: Decodable, Identifiable {
  public let id, name, role: String
  public let number: Int
}
public struct Arena: Decodable, Identifiable {
  public let id, name, mode: String
}
public struct Profile: Codable, Identifiable {
  public var id = UUID(), tag = "", favorites = Set<String>(), power = Set<String>(),
    comfort = Set<String>()
  public init() {}
}
public struct Draft: Codable, Equatable {
  public var map = "", locked = false, redFirst = false, banning = true
  public var bans = [String](), picks = Array(repeating: "", count: 6)
  public init() {}
  // Storage is blue 0...2 then red 3...5, independent of turn order.
  public var order: [Int] { redFirst ? [3, 0, 1, 4, 5, 2] : [0, 3, 4, 1, 2, 5] }
  public var next: Int? { order.first { picks[$0].isEmpty } }
  public var used: Set<String> { Set(bans + picks).subtracting([""]) }
  public mutating func place(_ id: String, at index: Int? = nil) {
    guard !id.isEmpty, !used.contains(id) else { return }
    if banning && index == nil {
      if bans.count < 6 {
        bans.append(id)
        if bans.count == 6 { banning = false }
      }
    } else if let i = index ?? next, picks.indices.contains(i) {
      picks[i] = id
      banning = false
    }
  }
  public mutating func reset() {
    let old = self
    self = Draft()
    redFirst = old.redFirst
    if old.locked {
      locked = true
      map = old.map
    }
  }
  public mutating func merge(_ observed: Draft) {
    if !locked && !observed.map.isEmpty { map = observed.map }
    for key in observed.bans where bans.count < 6 && !used.contains(key) { bans.append(key) }
    for i in order where picks[i].isEmpty { place(observed.picks[i], at: i) }
  }
}
public struct Entry: Codable, Identifiable {
  public var id = UUID(), date = Date(), draft: Draft, result = 0
  public init(_ d: Draft) { draft = d }
}
public struct Library: Decodable {
  public let heroes: [Hero], maps: [Arena], aliases: [String: String],
    sprachen: [String: [String: String]]
  public static func load(_ data: Data) throws -> Library {
    guard data.count < 6_000_000 else { throw CocoaError(.fileReadTooLarge) }
    let l = try JSONDecoder().decode(Self.self, from: data)
    guard !l.heroes.isEmpty, !l.maps.isEmpty, l.heroes.count <= 300, l.maps.count <= 500,
      Set(l.heroes.map(\.id)).count == l.heroes.count, Set(l.maps.map(\.id)).count == l.maps.count
    else { throw CocoaError(.fileReadCorruptFile) }
    return l
  }
  public func t(_ key: String, _ lang: String) -> String { sprachen[lang]?[key] ?? key }
  public func name(_ id: String) -> String { heroes.first { $0.id == id }?.name ?? id }
  public func mapKey(_ text: String) -> String? {
    let s = Self.clean(text)
    return maps.first { $0.id == s || Self.clean($0.name) == s }?.id
  }
  public static func clean(_ s: String) -> String {
    s.uppercased().filter { $0.isLetter || $0.isNumber }
  }
  public func heroKey(_ text: String) -> String? {
    let raw = text.uppercased()
    let key = Self.clean(raw)
    let id = aliases[raw] ?? aliases[key] ?? key
    return heroes.first { $0.id == id || Self.clean($0.name) == key }?.id
  }
  // Transparent local heuristic. No server score or probability is inferred.
  public func suggestions(_ draft: Draft, profile: Profile, mine: Int, power: Bool, favorites: Bool)
    -> [(hero: Hero, score: Int)]
  {
    guard let slot = draft.next else { return [] }
    let mineNow = !draft.banning && mine == slot
    let role = Dictionary(uniqueKeysWithValues: heroes.map { ($0.id, $0.role) })
    let team = slot / 3
    let allies = draft.picks.indices.filter { $0 / 3 == team }.compactMap { role[draft.picks[$0]] }
    let enemy = draft.picks.indices.filter { $0 / 3 != team }.compactMap { role[draft.picks[$0]] }
    let mode = maps.first { $0.id == draft.map }?.mode ?? ""
    let fits = [
      "HEIST": ["AntiTank", "Thrower"], "KNOCKOUT": ["Sniper", "Assassin"],
      "BOUNTY": ["Sniper", "Thrower"], "BRAWLBALL": ["Tank", "AntiTank"],
      "GEMGRAB": ["Control", "Support"], "HOTZONE": ["Control", "Thrower"],
    ]
    let counters = [
      "Tank": "AntiTank", "Thrower": "Assassin", "Sniper": "Assassin", "Assassin": "Tank",
      "Control": "Thrower", "Support": "Sniper", "AntiTank": "Sniper",
    ]
    let used = draft.used
    var result = [(hero: Hero, score: Int)]()
    for h in heroes where !used.contains(h.id) {
      if mineNow
        && ((power && !profile.power.contains(h.id))
          || (favorites && !profile.favorites.contains(h.id)))
      {
        continue
      }
      var value = (fits[mode] ?? []).contains(h.role) ? 3 : 0
      if !draft.banning {
        if !allies.contains(h.role) { value += 2 }
        if mineNow && profile.comfort.contains(h.id) { value += 2 }
        for r in enemy {
          if counters[r] == h.role { value += 3 }
          if counters[h.role] == r { value -= 2 }
        }
      }
      result.append((h, value))
    }
    return result.sorted {
      $0.score == $1.score ? $0.hero.number < $1.hero.number : $0.score > $1.score
    }
  }
}
public struct Stable {
  public private(set) var generation = 0
  private var empty = 0
  private var last = Draft(), repeats = Array(repeating: 0, count: 6)
  public private(set) var draft = Draft()
  public init() {}
  public mutating func feed(_ d: Draft) {
    if d.used.isEmpty && d.map.isEmpty {
      empty += 1
    } else {
      if empty >= 8 && draft.next == nil {
        draft = Draft()
        last = Draft()
        generation += 1
        repeats = Array(repeating: 0, count: 6)
      }
      empty = 0
    }
    if !d.map.isEmpty && last.map == d.map && d.map != draft.map {
      if !draft.map.isEmpty {
        generation += 1
        draft = Draft()
        repeats = Array(repeating: 0, count: 6)
      }
      draft.map = d.map
    }
    for i in 0..<6 {
      repeats[i] = last.picks[i] == d.picks[i] ? repeats[i] + 1 : 1
      if repeats[i] >= 2 && draft.picks[i].isEmpty { draft.place(d.picks[i], at: i) }
    }
    for b in d.bans where last.bans.contains(b) && !draft.used.contains(b) && draft.bans.count < 6 {
      draft.bans.append(b)
    }
    last = d
  }
}
