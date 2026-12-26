#!/bin/bash
set -euo pipefail
mkdir -p out
common=(-project Slengine.xcodeproj -derivedDataPath "$PWD/DerivedData")
case "${1:-all}" in
 prepare)
  test -f Config/Local.xcconfig || cp Config/Example.xcconfig Config/Local.xcconfig
  xcodebuild -version
  xcrun --sdk iphoneos --show-sdk-version
  xcodegen --version
  swift package resolve
  xcodegen generate
  xcodebuild -list -project Slengine.xcodeproj
  ;;
 Simulator)
  sdk=$(xcrun --sdk iphonesimulator --show-sdk-version)
  device=$(xcrun simctl list devices available -j | python3 -c '
import json,sys
available=json.load(sys.stdin)["devices"]
preferred="iOS-"+sys.argv[1].replace(".","-")
for runtime in sorted(available,key=lambda key: not key.endswith(preferred)):
    if "iOS" not in runtime: continue
    for d in available[runtime]:
        if "iPhone" in d["name"]:
            print(runtime,d["name"],file=sys.stderr)
            print(d["udid"])
            sys.exit(0)
sys.exit("No available iPhone runtime")' "$sdk")
  xcodebuild "${common[@]}" -scheme Slengine -destination "platform=iOS Simulator,id=$device" -parallel-testing-enabled NO test 2>&1 | tee out/simulator.log
  ;;
 PictureOnly|Slengine)
  scheme=$1
  dest="$PWD/out/$scheme-UNSIGNED.ipa"
  rm -f "$dest" "$dest.sha256"
  xcodebuild "${common[@]}" -scheme "$scheme" -destination 'generic/platform=iOS' -configuration Release ARCHS=arm64 CODE_SIGNING_ALLOWED=NO build 2>&1 | tee "out/$scheme.log"
  dir=$(mktemp -d)
  trap 'rm -rf "$dir"' EXIT
  mkdir "$dir/Payload"
  app="$dir/Payload/$scheme.app"
  ditto "DerivedData/Build/Products/Release-iphoneos/$scheme.app" "$app"
  python3 Tools/verify.py "$app" "$scheme"
  for bundle in "$app" "$app"/PlugIns/*.appex;do
   test -d "$bundle" || continue
   executable=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$bundle/Info.plist")
   test -x "$bundle/$executable"
   xcrun lipo -info "$bundle/$executable"
   xcrun lipo -verify_arch arm64 "$bundle/$executable"
  done
  (cd "$dir" && zip -qry product.ipa Payload && unzip -tq product.ipa)
  python3 Tools/inspect_ipa.py "$dir/product.ipa"
  mv "$dir/product.ipa" "$dest"
  (cd out && shasum -a 256 "$scheme-UNSIGNED.ipa" | tee "$scheme-UNSIGNED.ipa.sha256")
  ;;
 all)
  bash "$0" prepare
  status=0
  for task in PictureOnly Slengine Simulator;do bash "$0" "$task" || status=1;done
  swift test || status=1
  exit "$status"
  ;;
 *) exit 2 ;;
esac
