import DraftKit
import SwiftUI

struct Diagnostics: View {
  @EnvironmentObject var s: Store
  @StateObject var picture = Picture()
  @State var output = Output.off
  @State var consent = false
  @State var reveal = false
  @State var loop = "—"
  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 15) {
          Preview(picture: picture).aspectRatio(s.p.compact ? 3.33 : 2, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 18))
          HStack {
            Button(picture.active ? "■ PiP" : "▶ PiP") { picture.toggle() }.buttonStyle(
              .borderedProminent)
            Text(picture.status).font(.caption)
          }
          #if SOLO
            Text(s.local("PiP-only diagnostic • local clock", "اختبار النافذة فقط • ساعة محلية"))
          #else
            Text(
              s.local(
                "Without a session PiP shows a local clock only.",
                "بدون جلسة بتشوف مؤقتًا محليًا فقط في النافذة."))
            Divider()
            Label(s.channel == nil ? "App Group ×" : "App Group ✓", systemImage: "link")
            Button("1 · " + s.local("Test atomic message", "اختبار الرسالة المحلية") + " " + loop) {
              guard let c = s.channel else {
                loop = "×"
                return
              }
              let t = Ticket(marker: true)
              defer { c.clear(t) }
              do {
                try c.arm(t)
                try c.send(
                  Pulse(ticket: t, sequence: 1, marker: 42, orientation: 1, draft: Draft()))
                loop = c.read(t, after: 0)?.marker == 42 ? "✓" : "×"
              } catch { loop = "×" }
            }.disabled(s.ticket != nil)
            Text(
              s.local(
                "This checks local storage only. Prepare a session, then use the system button within 3 minutes.",
                "هذا يفحص التخزين فقط. جهّز الجلسة واضغط زر البث خلال ٣ دقائق.")
            ).font(.caption)
            Picker("OBS", selection: $output) {
              Text(s.local("Off", "إيقاف")).tag(Output.off)
              Text(s.local("Draft only", "المسودة فقط")).tag(Output.board)
              Text("Screen · 640").tag(Output.smooth30)
              Text("Screen · 960").tag(Output.sharpHD)
            }.disabled(s.ticket != nil)
              .confirmationDialog(
                s.local(
                  "Share over unencrypted HTTP on trusted Wi-Fi? Anyone with the link can view it.",
                  "مشاركة عبر شبكة واي فاي موثوقة باتصال غير مشفّر؟ أي شخص معه الرابط يقدر يشوف المحتوى."
                ), isPresented: $consent, titleVisibility: .visible
              ) {
                Button(
                  output == .board
                    ? s.local("Share draft only", "مشاركة المسودة فقط")
                    : s.local(
                      "Share my entire screen including other apps",
                      "مشاركة شاشتي كاملة بما فيها التطبيقات الأخرى"), role: .destructive
                ) {
                  s.prepare(marker: false, output: output)
                  output = .off
                  reveal = false
                }
              }
            if let t = s.ticket, t.output != .off {
              Text(t.output == .board ? "OBS · Draft" : "⚠ OBS · FULL SCREEN").foregroundStyle(
                .orange)
              if let port = s.pulse?.port, let ip = wifiAddress() {
                let link = "http://" + ip + ":" + String(port) + "/" + t.link.uuidString + "/"
                Button(reveal ? s.t("Hide IP") : s.t("Show IP")) { reveal.toggle() }
                if reveal { Text(link).textSelection(.enabled).privacySensitive() }
                Button(s.t("Copy link")) {
                  UIPasteboard.general.setItems(
                    [["public.utf8-plain-text": link]],
                    options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(120)])
                }
              } else {
                Text(s.t("Connect to Wi-Fi …"))
              }
            }
            HStack {
              Button("2 · " + s.local("Markers", "العلامات")) { s.prepare(marker: true) }
              Button(s.t("Start live")) {
                if output == .off { s.prepare(marker: false) } else { consent = true }
              }
            }.buttonStyle(.bordered).disabled(s.ticket != nil)
            HStack {
              BroadcastButton().frame(width: 48, height: 48).background(.white, in: Circle())
              Text("3 · " + s.local("Start or stop screen broadcast", "بدء بث الشاشة أو إيقافه"))
            }
            TimelineView(.periodic(from: .now, by: 0.5)) { _ in
              VStack(alignment: .leading) {
                ForEach(Array(s.lines().enumerated()), id: \.offset) { row in
                  Text(row.element).font(.system(.body, design: .monospaced))
                }
              }
            }
            Text(
              s.local(
                "4 · For simultaneous testing start PiP and play Markers.mp4 in Photos. End broadcast using the system control.",
                "٤ · للاختبار المتزامن شغّل النافذة وافتح Markers.mp4 في الصور. أوقف البث من زر النظام."
              ))
            Button(s.local("Cancel session", "إلغاء الجلسة"), role: .destructive) { s.clear() }
          #endif
        }.padding()
      }.navigationTitle("Draft Lab · PiP")
        .onAppear {
          picture.lines = { [weak s] in s?.lines() ?? [] }
          picture.compact = s.p.compact
          picture.alpha = CGFloat(s.p.brightness)
          picture.prepare()
        }
    }
  }
}
