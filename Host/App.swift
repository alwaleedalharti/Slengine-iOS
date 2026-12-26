import CoreImage
import DraftKit
import PhotosUI
import SwiftUI

@main struct SlengineApp: App {
  @StateObject var store = Store()
  var body: some Scene {
    WindowGroup {
      Root().environmentObject(store).preferredColorScheme(.dark).tint(.mint)
        .environment(\.layoutDirection, store.arabic ? .rightToLeft : .leftToRight)
        .environment(\.locale, Locale(identifier: store.p.language))
        .alert(
          "Draft Lab",
          isPresented: Binding(get: { !store.error.isEmpty }, set: { if !$0 { store.error = "" } })
        ) {
          Button("OK") { store.error = "" }
        } message: {
          Text(store.error)
        }
    }
  }
}
struct Root: View {
  @EnvironmentObject var s: Store
  var body: some View {
    #if SOLO
      Diagnostics()
    #else
      if !s.p.accepted {
        NavigationStack {
          Form {
            Section("DRAFT LAB   /   iOS") {
              Text(
                s.local(
                  "Unofficial fan project, not endorsed by Supercell. Use may break game rules and put your account at risk. Follow the rules and ask a parent if under 18.",
                  "مشروع جماهيري غير رسمي وغير معتمد من Supercell. الاستخدام قد يخالف قواعد اللعبة ويعرّض حسابك للعقوبات. التزم بالقواعد واستأذن ولي أمرك إذا كان عمرك أقل من ١٨."
                ))
              Text(
                s.local(
                  "Suggestions are offline estimates and may be wrong. During a broadcast ReplayKit sees your screen. Use test footage, hide notifications and stop recording before opening private content.",
                  "الاقتراحات تقديرات محلية وقد تخطئ. أثناء البث يستقبل ReplayKit صور الشاشة. استخدم تسجيلًا تجريبيًا وأخفِ الإشعارات وأوقف البث قبل فتح محتوى خاص."
                ))
              Button(
                s.local("I understand and accept the risk", "قرأت التنبيه وأتحمل مسؤولية الاستخدام")
              ) { s.p.accepted = true }
            }
          }.navigationTitle(s.local("Before you start", "قبل البداية"))
        }
      } else {
        TabView {
          DraftScreen().tabItem {
            Label(s.local("Draft", "المسودة"), systemImage: "square.grid.2x2.fill")
          }
          Diagnostics().tabItem { Label(s.local("Live", "مباشر"), systemImage: "pip") }
          History().tabItem { Label(s.local("History", "السجل"), systemImage: "clock") }
          Settings().tabItem { Label(s.local("Settings", "الإعدادات"), systemImage: "gearshape") }
        }
      }
    #endif
  }
}

struct LoadPack: View {
  @EnvironmentObject var s: Store
  @State private var open = false
  var body: some View {
    Button {
      open = true
    } label: {
      Label(
        s.local("Import or refresh Slengine.json", "استيراد أو تحديث Slengine.json"),
        systemImage: "tray.and.arrow.down")
    }
    .fileImporter(isPresented: $open, allowedContentTypes: [.json]) { result in
      switch result {
      case .success(let url): s.install(url)
      case .failure(let err): s.error = err.localizedDescription
      }
    }
  }
}

struct DraftScreen: View {
  @EnvironmentObject var s: Store
  @State private var search = ""
  @State private var mapSearch = ""
  @State private var role = ""
  @State private var slot: Int?
  @State private var photo: PhotosPickerItem?
  @State private var maps = false
  @State private var reading = false
  var d: Draft { s.p.draft }
  func select(_ key: String) {
    let at = slot
    s.change { $0.place(key, at: at) }
    slot = nil
  }
  var body: some View {
    NavigationStack {
      List {
        if let lib = s.library {
          Section {
            HStack {
              Button {
                maps = true
              } label: {
                Label(
                  lib.maps.first { $0.id == d.map }?.name ?? s.t("Choose map"), systemImage: "map")
              }
              Spacer()
              Button {
                s.change { $0.locked.toggle() }
              } label: {
                Image(systemName: d.locked ? "lock.fill" : "lock.open")
              }
              Button(d.redFirst ? s.t("Red FP") : s.t("Blue FP")) {
                s.change { $0.redFirst.toggle() }
              }.tint(d.redFirst ? .pink : .cyan)
            }.buttonStyle(.borderless)
            teams
            HStack {
              Button(s.t("Bans") + " \(d.bans.count)/6") {
                slot = nil
                s.change { $0.banning = true }
              }
              ForEach(d.bans, id: \.self) { id in
                Button(s.name(id)) { s.change { $0.bans.removeAll { $0 == id } } }.lineLimit(1)
                  .minimumScaleFactor(0.5)
              }
            }.buttonStyle(.borderless).tint(.orange)
            if d.banning { Button(s.t("Go to picks")) { s.change { $0.banning = false } } }
            HStack {
              Button(s.t("Undo")) {
                slot = nil
                if let old = s.undo.popLast() { s.p.draft = old }
              }.disabled(s.undo.isEmpty)
              Spacer()
              PhotosPicker(selection: $photo, matching: .images) {
                Label(reading ? "…" : s.t("Discord mode"), systemImage: "photo")
              }.disabled(reading)
            }.buttonStyle(.borderless)
          }
          Section(
            s.t("Estimate") + " · " + s.local("Offline", "بدون اتصال") + " · "
              + (d.banning ? s.t("Best ban") : s.t("Suggestions"))
          ) {
            if d.next == nil {
              Text(s.t("Draft done"))
            } else if s.suggestions().isEmpty {
              Text(s.t("No P11/favourite fits"))
            } else {
              ForEach(s.suggestions().prefix(5), id: \.hero.id) { item in
                Button {
                  select(item.hero.id)
                } label: {
                  HStack {
                    Text(item.hero.name).bold()
                    Spacer()
                    Text(item.hero.role).foregroundStyle(.secondary)
                    Text("\(item.score)").monospacedDigit()
                  }
                }
              }
            }
          }
          Section {
            TextField(s.t("Search brawler"), text: $search)
            Picker(s.t("All"), selection: $role) {
              Text(s.t("All")).tag("")
              ForEach(Set(lib.heroes.map(\.role)).sorted(), id: \.self) { Text($0).tag($0) }
            }
            if let i = slot {
              Button(s.t("Clear slot")) {
                s.change { $0.picks[i] = "" }
                slot = nil
              }
            }
            ForEach(
              lib.heroes.filter {
                (role.isEmpty || role == $0.role)
                  && (search.isEmpty || $0.name.localizedCaseInsensitiveContains(search))
              }
            ) { h in
              Button {
                select(h.id)
              } label: {
                HStack {
                  Text(h.name)
                  Spacer()
                  if s.current.power.contains(h.id) { Text("P11") }
                  if s.current.favorites.contains(h.id) { Image(systemName: "star.fill") }
                  Text(h.role).foregroundStyle(.secondary)
                }
              }.disabled(d.used.contains(h.id))
            }
          }
        } else {
          LoadPack()
        }
      }
      .navigationTitle("Draft Lab")
      .toolbar {
        Button(s.t("New draft")) {
          slot = nil
          s.change { $0.reset() }
        }
      }
      .sheet(isPresented: $maps) {
        NavigationStack {
          List(
            (s.library?.maps ?? []).filter {
              mapSearch.isEmpty
                || ($0.name + " " + $0.mode).localizedCaseInsensitiveContains(mapSearch)
            }
          ) { a in
            Button {
              s.change { $0.map = a.id }
              maps = false
            } label: {
              VStack(alignment: .leading) {
                Text(a.name)
                Text(a.mode).font(.caption).foregroundStyle(.secondary)
              }
            }
          }.searchable(text: $mapSearch, prompt: s.t("Search map or mode")).navigationTitle(
            s.t("Choose map"))
        }
      }
      .onChange(of: photo) { _, new in
        guard let item = new, let reader = s.reader else { return }
        reading = true
        Task {
          defer {
            reading = false
            photo = nil
          }
          guard let data = try? await item.loadTransferable(type: Data.self),
            let image = CIImage(data: data, options: [.applyOrientationProperty: true])
          else {
            s.error = s.t("The image could not be loaded.")
            return
          }
          let draft = await Task.detached { reader.scan(image) }.value
          if draft.map.isEmpty && draft.used.isEmpty {
            s.error = s.t("No draft found. Use a screenshot that shows the whole draft.")
          } else {
            s.change { $0.merge(draft) }
          }
        }
      }
    }
  }
  var teams: some View {
    HStack {
      ForEach(0..<2, id: \.self) { team in
        VStack(alignment: .leading) {
          Text(s.t(team == 0 ? "Blue" : "Red")).bold()
          ForEach(0..<3, id: \.self) { pos in
            let i = team * 3 + pos
            Button {
              slot = slot == i ? nil : i
              s.change { $0.banning = false }
            } label: {
              HStack {
                Text("P\((d.order.firstIndex(of:i) ?? 0)+1)").font(.caption)
                Text(d.picks[i].isEmpty ? "—" : s.p.names ? s.name(d.picks[i]) : d.picks[i])
                  .lineLimit(1).minimumScaleFactor(0.6)
                if s.p.slot == i { Image(systemName: "person.fill").font(.caption) }
                Spacer(minLength: 0)
              }.padding(7).background(
                (s.p.colors ? (team == 0 ? Color.cyan : Color.pink) : Color.gray).opacity(
                  (slot ?? (d.banning ? -1 : d.next)) == i ? 0.55 : 0.12),
                in: RoundedRectangle(cornerRadius: 9))
            }.buttonStyle(.borderless)
          }
        }.foregroundStyle(team == 0 ? Color.cyan : Color.pink)
      }
    }
  }
}

struct Settings: View {
  @EnvironmentObject var s: Store
  @State var q = ""
  var body: some View {
    NavigationStack {
      Form {
        Section {
          LoadPack()
          Picker(s.t("Language"), selection: $s.p.language) {
            ForEach(["en", "ar", "es", "fr", "it", "ja", "pl", "pt", "tr", "uk"], id: \.self) {
              Text(Locale(identifier: $0).localizedString(forLanguageCode: $0) ?? $0).tag($0)
            }
          }
        }
        Section(s.t("Saved accounts")) {
          Picker(s.t("Your profile"), selection: $s.p.index) {
            ForEach(s.p.profiles.indices, id: \.self) { i in
              Text(s.p.profiles[i].tag.isEmpty ? "#\(i+1)" : s.p.profiles[i].tag).tag(i)
            }
          }
          TextField(s.t("Your player tag"), text: $s.p.profiles[s.p.index].tag)
            .textInputAutocapitalization(.characters)
          Button(s.t("Another account")) {
            s.p.profiles.append(Profile())
            s.p.index = s.p.profiles.count - 1
          }
          Button(s.t("Delete"), role: .destructive) {
            let i = s.p.index
            s.p.index = 0
            if s.p.profiles.count == 1 {
              s.p.profiles = [Profile()]
            } else {
              s.p.profiles.remove(at: i)
            }
          }
          Picker(s.t("Your pick"), selection: $s.p.slot) {
            Text(s.t("Not my pick")).tag(-1)
            ForEach(0..<6, id: \.self) { i in Text(s.t(i < 3 ? "Blue" : "Red") + " \(i%3+1)").tag(i)
            }
          }
          Toggle(s.t("Only Power 11"), isOn: $s.p.onlyPower)
          Toggle(s.t("Only favorites on my pick"), isOn: $s.p.onlyFavorites)
          NavigationLink(s.t("Profile and favorites")) {
            List(
              s.library?.heroes.filter { q.isEmpty || $0.name.localizedCaseInsensitiveContains(q) }
                ?? []
            ) { h in
              HStack {
                Text(h.name)
                Spacer()
                flag(h.id, \.favorites, "star")
                flag(h.id, \.power, "11.circle")
                flag(h.id, \.comfort, "heart")
              }
            }.searchable(text: $q)
          }
        }
        Section(s.t("Display")) {
          Toggle(s.t("Brawler colors"), isOn: $s.p.colors)
          Toggle(s.t("Brawler names"), isOn: $s.p.names)
          Toggle(s.t("Compact overlay"), isOn: $s.p.compact)
          Toggle(s.t("Read tips aloud when live"), isOn: $s.p.speech)
          Text(s.local("PiP text brightness", "سطوع نص النافذة"))
          Slider(value: $s.p.brightness, in: 0.5...1)
          Button(s.t("Terms of use")) { s.p.accepted = false }
        }
      }.navigationTitle(s.t("Settings"))
    }
  }
  func flag(_ id: String, _ path: WritableKeyPath<Profile, Set<String>>, _ icon: String)
    -> some View
  {
    let on = s.current[keyPath: path].contains(id)
    return Button {
      var value = s.current[keyPath: path]
      if on { value.remove(id) } else { value.insert(id) }
      s.p.profiles[s.p.index][keyPath: path] = value
    } label: {
      Image(systemName: icon + (on ? ".fill" : ""))
    }.buttonStyle(.borderless)
  }
}

struct History: View {
  @EnvironmentObject var s: Store
  @State var confirm = false
  var body: some View {
    NavigationStack {
      List {
        let wins = s.p.history.filter { $0.result == 1 }.count
        let losses = s.p.history.filter { $0.result == -1 }.count
        Text(s.local("Wins \(wins) · Losses \(losses)", "فوز \(wins) · خسارة \(losses)"))
        ForEach($s.p.history) { $entry in
          let d = entry.draft
          let report =
            d.map + "\n" + d.picks.prefix(3).joined(separator: ", ") + "\nvs "
            + d.picks.suffix(3).joined(separator: ", ") + "\n" + s.t("Bans") + ": "
            + d.bans.joined(separator: ", ")
          VStack(alignment: .leading) {
            Text(entry.date, style: .date).foregroundStyle(.secondary)
            Text(report)
            Picker(s.t("Result"), selection: $entry.result) {
              Text("—").tag(0)
              Text(s.t("Win")).tag(1)
              Text(s.local("Loss", "خسارة")).tag(-1)
            }.pickerStyle(.segmented)
            ShareLink(item: report)
          }
        }.onDelete { s.p.history.remove(atOffsets: $0) }
      }.navigationTitle(s.t("History")).toolbar { Button(s.t("Delete all")) { confirm = true } }
        .confirmationDialog(s.t("Delete all saved drafts?"), isPresented: $confirm) {
          Button(s.t("Delete all"), role: .destructive) { s.p.history = [] }
        }
    }
  }
}
