import AVFoundation
import DraftKit
import SwiftUI

struct Preferences: Codable {
  var language = Locale.preferredLanguages.first?.components(separatedBy: "-").first ?? "en"
  var profiles = [Profile()], index = 0, slot = 0, onlyPower = false, onlyFavorites = false
  var compact = false, speech = false, names = true, colors = true, reduced = false,
    brightness = 1.0
  var history = [Entry](), draft = Draft(), accepted = false
}
final class Store: ObservableObject {
  @Published var p: Preferences {
    didSet {
      if let data = try? JSONEncoder().encode(p) {
        UserDefaults.standard.set(data, forKey: "local.v1")
      }
    }
  }
  @Published var reader = Files.load()
  @Published var error = ""
  @Published var pulse: Pulse?
  @Published var ticket: Ticket?
  @Published var missed = 0
  @Published var changes = 0
  @Published var undo = [Draft]()
  private var generation = 0
  private var prior: Int?, timer: Timer?
  private let voice = AVSpeechSynthesizer()
  var library: Library? { reader?.library }
  var current: Profile { p.profiles[p.index] }
  var channel: Channel? { Files.channel }
  var arabic: Bool { p.language == "ar" }
  func local(_ en: String, _ ar: String) -> String { arabic ? ar : en }
  func t(_ s: String) -> String { library?.t(s, p.language) ?? s }
  func name(_ id: String) -> String { library?.name(id) ?? id }
  init() {
    p =
      UserDefaults.standard.data(forKey: "local.v1").flatMap {
        try? JSONDecoder().decode(Preferences.self, from: $0)
      } ?? Preferences()
    if let t = channel?.ticket { ticket = t }
    timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
      self?.poll()
    }
  }
  func suggestions() -> [(hero: Hero, score: Int)] {
    library?.suggestions(
      p.draft, profile: current, mine: p.slot, power: p.onlyPower, favorites: p.onlyFavorites) ?? []
  }
  func change(_ edit: (inout Draft) -> Void) {
    var d = p.draft
    edit(&d)
    guard d != p.draft else { return }
    undo = Array((undo + [p.draft]).suffix(30))
    p.draft = d
    if d.next == nil && p.history.first?.draft != d { p.history.insert(Entry(d), at: 0) }
    if p.speech, ticket != nil, let pick = suggestions().first?.hero.name {
      let msg = AVSpeechUtterance(string: pick)
      msg.voice = AVSpeechSynthesisVoice(language: "en-US")
      voice.stopSpeaking(at: .immediate)
      voice.speak(msg)
    }
  }
  func install(_ url: URL) {
    let access = url.startAccessingSecurityScopedResource()
    defer { if access { url.stopAccessingSecurityScopedResource() } }
    do {
      guard let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size <= 6_000_000
      else { throw CocoaError(.fileReadTooLarge) }
      let data = try Data(contentsOf: url)
      let model = try Reader(data: data)
      try FileManager.default.createDirectory(
        at: Files.pack.deletingLastPathComponent(), withIntermediateDirectories: true)
      try data.write(to: Files.pack, options: .atomic)
      reader = model
    } catch { self.error = error.localizedDescription }
  }
  func prepare(marker: Bool, output: Output = .off) {
    guard let channel else {
      error = local("No App Group", "مجموعة التطبيقات غير متاحة")
      return
    }
    guard marker || reader != nil else {
      error = "Slengine.json"
      return
    }
    let t = Ticket(marker: marker, output: output)
    do {
      try channel.arm(t)
      ticket = t
      generation = 0
      pulse = nil
      missed = 0
      changes = 0
      prior = nil
    } catch { self.error = error.localizedDescription }
  }
  func clear() {
    if let t = ticket { channel?.clear(t) }
    ticket = nil
    pulse = nil
    prior = nil
  }
  func poll() {
    guard let t = ticket, let channel else { return }
    guard channel.ticket?.nonce == t.nonce else {
      ticket = nil
      pulse = nil
      return
    }
    guard let event = channel.read(t, after: pulse?.sequence ?? 0) else { return }
    pulse = event
    guard event.fresh() else { return }
    if let value = event.marker, value != prior {
      if let prior, value > prior { missed += max(0, value - prior - 1) }
      prior = value
      changes += 1
    }
    if !t.marker {
      let reset = event.generation != generation
      generation = event.generation
      change { d in
        if reset { d.reset() }
        d.merge(event.draft)
      }
    }
  }
  func lines() -> [String] {
    guard let t = ticket else { return [] }
    guard let pulse else { return [t.marker ? "MARKER" : "LIVE", self.t("WAITING")] }
    let age = Date().timeIntervalSince(pulse.at)
    let state = pulse.paused ? "PAUSED" : pulse.fresh() ? "LIVE" : "STALE"
    let info = String(format: "#%d   %.1fs   ↻%d", pulse.sequence, age, pulse.orientation)
    if t.marker {
      return [
        state, "M " + (pulse.marker.map { String($0) } ?? "—"), info,
        "Δ \(changes) · missed \(missed)",
        ProcessInfo.processInfo.thermalState.rawValue.description + " thermal",
      ]
    }
    let d = p.draft
    let names = suggestions().prefix(3).map { $0.hero.name }
    return [
      state + " • " + self.t("Estimate"), pulse.fresh() ? (names.first ?? "—") : "—", info,
      d.map + " " + (d.next.map { $0 < 3 ? "BLUE" : "RED" } ?? "✓"),
      pulse.fresh() ? names.dropFirst().joined(separator: " · ") : "",
    ]
  }
}
