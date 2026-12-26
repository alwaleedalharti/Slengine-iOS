# Observable parity ledger · Android 1.1.113

Evidence codes refer to static APK material unless explicitly marked runtime. A = AndroidManifest + MainActivity.onCreate/onPause/onResume. F = c3.F initialization and session state, g3.J startManual reference to SlengineSessionStore, g3.W. D = d3.d/f/k/q/n. L = LiveOverlayService.i/l/onStartCommand + notification. R = j3.n, z2.s, i3.f/k/l/o. S = sprachen keys (intent only). N = c3.q/p/o/I/b/D network construction. E = e3.c/l relay. Names use original package letters, sometimes renamed by JADX. No endpoint was contacted to obtain an answer. VERIFIED refers only to the narrow check in the test column. Apple behavior requires a device even when Linux assertions pass.

|Behavior|Evidence|iOS equivalent|Test|Status|Gap|
|---|---|---|---|---|---|
|Startup/session|A F|SwiftUI Store defaults|relaunch|PARTIAL|no Android migration|
|Terms, age and account warnings|S|first-use gate|new install|PARTIAL|abbreviated legal copy|
|Game launch|A S|switch manually|phone|NOT-IMPLEMENTED|no verified URL scheme|
|Update check|A S|local build only|version|NOT-IMPLEMENTED|no Android release feed on iOS|
|Catalog identifiers and map fallback|D|private importer|testReferencePack|VERIFIED|111 heroes, 32 fallback maps only|
|Character artwork|D n, figuren m/u|text keys|inspect model|NOT-IMPLEMENTED|dimensions and URL overrides, no remote images|
|Rank, role, mode, brand PNGs|official 23 files|text/SF symbols|visual diff|PARTIAL|no embedded artwork|
|Map search by name/mode|D S|map sheet|Hard Rock Mine|IMPLEMENTED-UNVERIFIED|device|
|Lock map across resets|S|Draft.reset|testBanLimitAndReset|VERIFIED|UI pending|
|Manual ban entry and removal|F D S|ban row|six bans|PARTIAL|duplicate policy and per-side handling need comparison|
|First side and snake turns|D k.e|Draft.order|testSnakeAndCorrection|VERIFIED|UI unverified|
|Partial slots and duplicates|D k.c R|place/merge|testRepeatedPartialAndMapChange|PARTIAL|Android also checks team counts|
|Clear, replace, undo|S F|slot override, undo stack|select P2 twice|IMPLEMENTED-UNVERIFIED|device|
|My pick and double turn cues|D S|slot and turn highlight|red first|PARTIAL|no double banner|
|Role and text filters|D S|catalog list|search|IMPLEMENTED-UNVERIFIED|sorting choices incomplete|
|Save and switch accounts|F S|local tag list|relaunch|PARTIAL|manual tags only|
|Player tag verification, P11, trophies|N bs-player|manual P11|bad tag|BLOCKED|authorized interface needed|
|Favorites and comfort|S|per-profile sets|testOffline|PARTIAL|comfort bonus differs|
|P11/favorite restriction on own turn|S|local intersections|testOffline|VERIFIED|synthetic filter only|
|Lobby rank, Elo and game sync|N bs-draft|manual W/L only|recorded set|BLOCKED|no documented integration|
|Ranked/pro, team ranks and factor selection|N q.e|none|compare settings|NOT-IMPLEMENTED|server controls omitted|
|Map-specific ban plans|N o, q.b|local mode fits|first ban|PARTIAL|no server plans|
|Pick ranking and more picks|N q.e|top five local points|testOffline|PARTIAL|no exact server ordering|
|Counter, synergy and risk detail|N S|role weighting|enemy tank|PARTIAL|no per-character matchup explanations|
|Set and win probabilities|N S|none|set fixture|BLOCKED|no verified probability model|
|Grades, best alternatives, accuracy|S|none|post-draft report|NOT-IMPLEMENTED|no comparable metrics|
|History autosave|F slengine_archive|six occupied slots|complete draft|PARTIAL|dedup differs|
|History deletion and sharing|S|swipe, confirm all, ShareLink|delete then relaunch|IMPLEMENTED-UNVERIFIED|text only|
|Win/loss statistics|S N|local totals|set result|PARTIAL|no daily sync|
|Language selection and RTL|F S|9 imported dictionaries and English fallback|Arabic.tsv + phone|PARTIAL|extra labels in English, no German base, layout pending|
|Arabic placeholders|S|415 source/target pairs|Tools/import.py|VERIFIED|251 exact DEX literals, 164 not confirmed verbatim|
|Refresh|R o/n, N boost, skeleton|local pack replacement|reimport|PARTIAL|no live feed or model update|
|Unavailable service warnings/retry|S|offline estimate labels|airplane mode|PARTIAL|no remote pause/retry|
|Recognition templates|R k.a/b/d|Patterns|testReferencePack|PARTIAL|full template self-check, thresholds simplified|
|Geometry and covered regions|j3.n, z2.s|fixed normalized boxes + magenta guard|real recording|PARTIAL|adaptive alignment, occlusion and feedback unproven|
|Map OCR|ML Kit assets, R|Vision title ROI|phone|PARTIAL|exact normalized names only|
|Discord one screenshot per pick|S|PhotosPicker|repeat fixture|PARTIAL|explicit import per frame|
|Live pick and ban acquisition|L R|throttled ReplayKit|recorded draft|PARTIAL|no device accuracy data|
|Repeated and ambiguous changes|R i3.f|margin and two frames|testImage, repeated partial|PARTIAL|no full temporal scoring|
|Draft end and next detection|L R|map change or gap after completion|testAutomaticReset|PARTIAL|heuristic, game phase unverified|
|Broadcast permission and stop|A L|system picker|start/stop|IMPLEMENTED-UNVERIFIED|profiles required|
|Android notification show/stop|L SHOW STOP|system broadcast control|stop|PARTIAL|no direct show action|
|Single-app capture|S|system screen broadcast|permission prompt|NOT-IMPLEMENTED|no app isolation|
|Cross-process updates|L equivalent|App Group nonce and pulse|testChannel|PARTIAL|local disk tested, phone pending|
|PiP clock|iOS diagnostic|AVSampleBufferDisplayLayer|PictureOnly|IMPLEMENTED-UNVERIFIED|hardware needed|
|New capture while backgrounded|iOS diagnostic|marker, sequence, age, stale|Markers.mp4|BLOCKED|no simultaneous physical proof|
|Audio and lifecycle|L S|mix, pause, flush|interrupt|IMPLEMENTED-UNVERIFIED|phone|
|Speak tips|S|AVSpeechSynthesizer|live pick|PARTIAL|voice, timing, coexistence|
|Move, resize, edge stash|S|system PiP|drag/pinch/swipe|PARTIAL|system constraints|
|Round menu, pick correction|L S|return to host|tap slot|PARTIAL|no direct PiP edits|
|Lock and tap through|S|none|tap game|NOT-IMPLEMENTED|system owns PiP hits|
|Read beneath overlay|S|avoid visible border|cover slot|PARTIAL|no underlying pixels guaranteed|
|Coverage warnings|S|none|cover map/pick/ban|NOT-IMPLEMENTED|no coverage count|
|Automatic hide during match|L S|none|match transition|NOT-IMPLEMENTED|PiP stays until stopped|
|Styles, cards, rail, island, dock|S|compact/full|switch|PARTIAL|two sizes only|
|Transparency, colors, names|S|brightness, team tint, IDs|settings|PARTIAL|no true alpha or per-hero colors|
|Reduced motion and preview|S|static PiP preview|settings|PARTIAL|no style carousel|
|OBS source, hide IP, copy|E S|Wi-Fi HTTP ephemeral URL|trusted LAN|IMPLEMENTED-UNVERIFIED|local network permission required|
|PC mirror smooth/HD|E l|consented 640/960 JPEG polling|phone/OBS|PARTIAL|no audio or throughput claim|
|Connected PC count|S|none|two viewers|NOT-IMPLEMENTED|no count|
|Disconnect|E S|stop broadcast|close client|PARTIAL|no independent in-session relay toggle|
|Distribution|iOS requirement|XcodeGen + preflight|Tools/check.py|BLOCKED|Apple builds and two signed profiles missing|
