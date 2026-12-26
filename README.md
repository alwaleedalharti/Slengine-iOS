# Draft Lab · independent iPhone port study

Native SwiftUI / UIKit, iOS 17 deployment target, intended validation on iPhone 12 Pro Max (A14) with iOS 26.4.2. This is an independent implementation in progress. See FEATURE_PARITY.md before using it. No online Slengine API is called. Local scores are role heuristics, never server probabilities.

For the original developer’s iOS release, web application and licensing boundaries, see [INTEGRATION.md](INTEGRATION.md). The two diagnostic products in this repository are built from independent Swift code.

## Reproduce

1. Run `swift test` with Swift 5.9+ from this directory. The private pack test skips when PACK is absent. Run `python3 Tools/check.py` for synthetic signing/metadata checks. FFmpeg with drawtext and libx264 can regenerate the silent test movie with `python3 Tools/video.py && python3 Tools/movie_check.py`.
2. The separate private companion contains Slengine.json, generated exclusively for this project. Keep it off Git and CI. To regenerate using the exact APK and official JADX 1.5.2 locally, run `jadx -j 4 --show-bad-code -d /private/path/ref /private/path/Slengine.apk`. The reference generated 32 decompiler errors. Verify the expected d3 sources exist, then run `python3 Tools/import.py /private/path/Slengine.apk /private/path/ref/sources`. Test with `PACK="$PWD/Private/Slengine.json" swift test`. The importer rejects a different APK hash. Never commit decompiled files. Import only your trusted JSON on the phone through Settings or the Draft tab. This keeps data out of unsigned builds. Import again to refresh local resources, between broadcasts.
3. On macOS with Xcode 26 and a matching iPhone simulator runtime, install [XcodeGen 2.49.1](https://github.com/yonaskolb/XcodeGen/releases/tag/2.49.1) as pinned by the workflow, run `cp Config/Example.xcconfig Config/Local.xcconfig` once, configure local IDs per SIGNING.md, then `bash Tools/build.sh`. For interactive development use `xcodegen generate && open Slengine.xcodeproj`. The full scheme embeds Broadcast. PictureOnly uses the same host identifier to allow the one available profile, so installing it can replace the full build. Use it first or configure a distinct authorized host ID. The standalone UI exposes only the clock test.
4. Use the public Slengine-iOS repository with standard GitHub-hosted runners only. Run Actions → iOS unsigned → Run workflow on the default branch or `gh workflow run ios.yml --repo alwaleedalharti/Slengine-iOS`, then `gh run list --workflow ios.yml --repo alwaleedalharti/Slengine-iOS` and `gh run download RUN_ID --repo alwaleedalharti/Slengine-iOS -n Slengine-UNSIGNED`. Hosted CI uses example identifiers only. External signing must also update BroadcastID and SharedGroup in the plists if changed. Prefer building locally with the allocated values. Unsigned archives cannot be installed directly.
5. Validate actual signatures per SIGNING.md. Follow DEVICE_AR.md for diagnostics. Never use competitive play as a test.

## Hosted validation

Use `gh workflow run ios.yml --ref main -f platform=macos-26-intel -f target=all` inside a checkout. Target choices are all, Devices, PictureOnly, Slengine or Simulator. The two device steps run independently, followed by packaging and tests. Verify extracted archives using `python3 Tools/inspect_ipa.py *.ipa` and compare their included SHA-256 files. If a local CLI cannot follow the artifact redirect, use the Actions run page or the authenticated GitHub connector. Artifacts expire after seven days. Do not commit any IPA or publish a release.

Run `gh workflow run android.yml --ref main` to validate an ephemeral x86_64 API 33 system without an APK. The runner must expose KVM. The only UI images to upload are Android Settings and Display. Private comparisons stay outside public workflows.

## Code map

DraftKit contains turn and reset rules, filtered suggestions, visual features, matching, marker decoding and atomic messages. Shared/Reader handles local catalog loading, Vision and Core Image. Host owns the profile, history, speech and PiP UI. Broadcast contains ReplayKit and the opt-in LAN relay. Local preferences contain user-entered tags and draft history. No login, analytics, private endpoint calls or credentials. The App Group stores the static catalog, ticket and current derived pulse. A crashed process may leave the last pulse until a new session is armed. The host rejects old nonces. The group must be dedicated to this project.

## Optional Windows comparison

Use a disposable MuMuPlayer instance without personal accounts. Select the local ADB executable and an already connected test instance using `adb devices`. Do not scan ports. Install the verified APK locally on that instance. Run `powershell -File Tools/compare.ps1 -Adb "C:\path\adb.exe" -Device "LOCAL_SERIAL" -Label "blue01"`. The helper exports only Slengine class, bounds and selected/clickable flags, and refuses ambiguous selection or another foreground app. Keep all results, local identifiers and any manual captures outside Git. PowerShell has not been run here.

Compare offline with Hard Rock Mine, blue first, ban Dynamike, then pick Shelly, Colt, Bull, Brock, Rico, Spike in sequence. Record actual team slots, displayed warnings, ranking order if present, and undo. Repeat red first, then test a partial screenshot twice and an empty screenshot. Compare the same inputs on iPhone. These are prescribed fixtures, not Android observations.

For a runnable Linux/macOS baseline use `swift run -c release DraftReplay Private/Slengine.json Fixtures/blue.json`. Replace the fixture with a JSON file of the same shape to replay a local scenario. Use `--patterns` instead of the fixture for an internal template consistency check. This CLI does not run iOS.
