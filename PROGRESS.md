# Resume record

Workspace started empty, without a repository, AGENTS.md or remote. Local project initialized in /workspace/Slengine. GitHub repository listing and gh showed no designated Slengine project. No remote created or changed. No workflow dispatched or usage billed by this project. Linux x86_64 Debian 13, nproc 5, cgroup CPU quota 4 cores, 16 GiB memory limit, approximately 30 GiB free initially. Java 21, Python, unzip, zip, FFmpeg and gh were present. Swift, SDK, emulator, JADX, Apktool and Xcode were absent. Official Apple Swift, Google and GitHub release downloads worked. Emulator self-update check warned. No APK analyzer or app service contacted.

## Commands

Use APK as the local path of the verified attachment. Temporary paths below are disposable. Tool versions and inputs used:

```bash
sha256sum "$APK"
unzip -l "$APK"
cd /tmp
curl -fsSL https://download.swift.org/swift-6.1.2-release/ubuntu2204/swift-6.1.2-RELEASE/swift-6.1.2-RELEASE-ubuntu22.04.tar.gz | tar xz
export PATH=/tmp/swift-6.1.2-RELEASE-ubuntu22.04/usr/bin:$PATH
curl -fsSL https://github.com/skylot/jadx/releases/download/v1.5.2/jadx-1.5.2.zip -o j.zip
unzip -q j.zip -d j
bash j/bin/jadx -j 4 --show-bad-code -d decomp "$APK"
curl -fsSL https://github.com/iBotPeaches/Apktool/releases/download/v2.11.1/apktool_2.11.1.jar -o a.jar
java -jar a.jar d "$APK" -o apk
curl -fsSL https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip -o sdk.zip
unzip -q sdk.zip
cmdline-tools/bin/sdkmanager --sdk_root=/tmp/sdk 'platform-tools' 'emulator' 'system-images;android-33;google_apis;x86_64'
mkdir -p /tmp/sdk/cmdline-tools
mv /tmp/cmdline-tools /tmp/sdk/cmdline-tools/latest
export ANDROID_HOME=/tmp/sdk
/tmp/sdk/emulator/emulator -accel-check
cd /workspace/Slengine
# Consolidated bounded rerun, only in a disposable environment
bash Tools/avd.sh "$APK"
python3 Tools/import.py "$APK" /tmp/decomp/sources
swift build
swift test
PACK="$PWD/Private/Slengine.json" swift test
PACK="$PWD/Private/Slengine.json" swift test -c release
swift run -c release DraftReplay Private/Slengine.json Fixtures/blue.json
.build/release/DraftReplay Private/Slengine.json --patterns
python3 Tools/video.py
python3 Tools/movie_check.py
python3 Tools/check.py
swiftc -frontend -parse Host/*.swift Shared/*.swift Broadcast/*.swift DeviceTests/*.swift
bash -n Tools/build.sh
bash -n Tools/avd.sh
```

The initial AVD tool placement outside the SDK caused a path error. Moving it under cmdline-tools/latest fixed that. Tools/avd.sh consolidates the retry with the same 420-second limit, disabled snapshots and audio, software graphics, two cores, and the emulator's explicit TCG option. No host security settings changed. Official downloads were used only in the isolated workspace.

## Resume here

Build the XcodeGen project locally on macOS using README.md. Resolve Apple-only compilation and simulator findings first. Run the PiP-only scheme on hardware. Obtain the explicit extension profile and dedicated group assignment discussed in SIGNING.md. Check simultaneous capture with the separate silent fixture before relying on live updates. Compare the fixture in README.md on a disposable Android device, then calibrate ROI geometry and confidence against user-authorized recordings. Exact ranking, profiles and Elo require an authorized documented contract for the network functionality. Revisit each ledger row individually. Do not upload the APK, catalog, local settings, private recordings or signing material to CI.
