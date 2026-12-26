#!/usr/bin/env bash
# Run only inside a dedicated disposable test environment.
set -euo pipefail
: "${ANDROID_HOME:?Set an isolated SDK root}"
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
export ANDROID_USER_HOME=$(mktemp -d)
export ANDROID_AVD_HOME="$ANDROID_USER_HOME/avd"
mkdir "$ANDROID_AVD_HOME"
export ANDROID_SERIAL=emulator-5584
echo no | avdmanager create avd -n Test -k 'system-images;android-33;google_apis;x86_64'
adb start-server
args=()
if ! emulator -accel-check;then
 export ANDROID_I_WANT_MY_TCG=yes
 args=(-accel off)
fi
timeout 420 emulator @Test -no-window -no-snapshot -no-audio -gpu swiftshader "${args[@]}" -cores 2 -memory 2048 -port 5584 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
while kill -0 "$pid" 2>/dev/null;do
 if [[ "$(timeout 6 adb shell getprop sys.boot_completed 2>/dev/null)" == 1 ]];then
  adb shell svc wifi disable
  adb shell svc data disable
  adb install "$1"
  adb shell am start -n com.slesdrafts.slengine/.MainActivity
  sleep 25
  if adb shell dumpsys window | grep mCurrentFocus | grep -q com.slesdrafts.slengine;then
   mkdir -p Private
   adb exec-out screencap -p >Private/start.png
  fi
  exit
 fi
 sleep 5
done
echo "Boot did not complete" >&2
exit 1
