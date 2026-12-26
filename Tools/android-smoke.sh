#!/usr/bin/env bash
# Disposable hosted runner only. Never accepts an APK or user data.
set -euo pipefail
mkdir -p out
exec > >(tee out/evidence.txt) 2>&1
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$PATH"
uname -m
test "$(uname -m)" = x86_64
grep -Eoc 'vmx|svm' /proc/cpuinfo || true
ls -l /dev/kvm
id -nG
command -v sdkmanager
sdkmanager --version
adb version
# On disposable GitHub runners use the existing kvm group for the emulator
# process only. Keep the runner UID and leave host device permissions intact.
run_emulator() {
  if [[ -r /dev/kvm && -w /dev/kvm ]];then
    emulator "$@"
  else
    test "${RUNNER_ENVIRONMENT:-}" = github-hosted || return 3
    sudo -n runuser -u "$(id -un)" -g kvm -- env HOME="$HOME" ANDROID_HOME="$ANDROID_HOME" \
      ANDROID_AVD_HOME="$ANDROID_AVD_HOME" "$ANDROID_HOME/emulator/emulator" "$@"
  fi
}
export ANDROID_AVD_HOME="$RUNNER_TEMP/avd"
mkdir -p "$ANDROID_AVD_HOME"
image='system-images;android-33;google_apis;x86_64'
if ! command -v emulator >/dev/null; then sdkmanager --install emulator > "$RUNNER_TEMP/emulator-install.log"; fi
if ldd "$ANDROID_HOME/emulator/qemu/linux-x86_64/qemu-system-x86_64" | grep -F "libpulse.so.0 => not found";then
  sudo -n apt-get update -qq
  sudo -n apt-get install -y --no-install-recommends libpulse0 libnss3 libx11-6 libxcomposite1 libxcursor1 libxi6 libxtst6 libxrandr2 libxkbcommon0 libgl1
fi
emulator -version | sed -n "1,2p"
run_emulator -accel-check
if ! test -f "$ANDROID_HOME/system-images/android-33/google_apis/x86_64/system.img";then
  sdkmanager --install "$image" > "$RUNNER_TEMP/sdk-install.log" || { tail -c 1200 "$RUNNER_TEMP/sdk-install.log"; exit 1; }
fi
echo no | avdmanager create avd -f -n Smoke -k "$image" -d pixel_4
adb start-server
export ANDROID_SERIAL=emulator-5584
run_emulator @Smoke -port 5584 -no-window -no-audio -no-snapshot -no-boot-anim -gpu swiftshader -accel on -memory 2048 -cores 2 >"$RUNNER_TEMP/emulator.log" 2>&1 &
pid=$!
cleanup(){
  status=$?
  if ((status!=0));then tail -n 30 "$RUNNER_TEMP/emulator.log";fi
  timeout 5 adb emu kill >/dev/null 2>&1 || kill "$pid" || true
}
trap cleanup EXIT
until [[ "$(timeout 4 adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == 1 ]];do
  kill -0 "$pid" && ((SECONDS<540)) || exit 1
  sleep 4
done
echo "sys.boot_completed=1"
adb get-state
adb shell getprop ro.product.cpu.abi
adb shell getprop ro.build.version.sdk
adb shell input keyevent KEYCODE_WAKEUP
adb shell wm dismiss-keyguard
capture(){
  sleep 3
  adb shell dumpsys window | grep 'mCurrentFocus=' | grep com.android.settings
  adb exec-out screencap -p > "out/$1.png"
  file "out/$1.png" | grep 'PNG image'
}
adb shell am start -W -a android.settings.SETTINGS
capture settings
adb shell input swipe 480 1500 480 520 400
adb shell am start -W -a android.settings.DISPLAY_SETTINGS
capture display
! cmp -s out/settings.png out/display.png || exit 1
adb shell input keyevent BACK
echo "Settings and Display captured, swipe and Back sent"
