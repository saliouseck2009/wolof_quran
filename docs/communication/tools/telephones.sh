#!/bin/bash
# The two simulated phones used to film, apart from any other:
#   telephones.sh iphone|android <empty or existing folder> [app]   create if needed, start, install and open the app
#   telephones.sh fin <folder>                                      stop and delete both
# The folder keeps what they need (iphone.id, avd/). The app is what app_de_tournage.sh prints.
set -euo pipefail
what=$1 folder=$2 app=${3:-}
id=com.saliouseck.wolofquran sdk=$HOME/Library/Android/sdk
port=${PORT:-5590} # Not 5580: other work on this computer uses it.
adb() { "$sdk/platform-tools/adb" -s "emulator-$port" "$@"; }
mine() { [ "$(adb emu avd name 2> /dev/null | head -1 | tr -d '\r')" = tuto ]; }
mkdir -p "$folder"
case $what in
iphone)
  [ -f "$folder/iphone.id" ] || xcrun simctl create tuto-iphone "iPhone 17 Pro" 2>/dev/null > "$folder/iphone.id"
  phone=$(cat "$folder/iphone.id")
  if ! xcrun simctl list devices | grep "$phone" | grep -q Booted; then
    xcrun simctl boot "$phone"; xcrun simctl bootstatus "$phone" > /dev/null
    xcrun simctl spawn "$phone" defaults write -g AppleLanguages -array fr-FR
    xcrun simctl spawn "$phone" defaults write -g AppleLocale fr_FR
    xcrun simctl shutdown "$phone"; xcrun simctl boot "$phone"; xcrun simctl bootstatus "$phone" > /dev/null
  fi
  xcrun simctl status_bar "$phone" override --time 20:30 --batteryState discharging --batteryLevel 100 --wifiBars 3 --cellularMode active --cellularBars 4 --operatorName ""
  xcrun simctl terminate "$phone" $id 2> /dev/null || true
  [ -z "$app" ] || xcrun simctl install "$phone" "$app"
  xcrun simctl launch "$phone" $id
  echo "$phone";;
android)
  if [ ! -d "$folder/avd/tuto.avd" ]; then
    mkdir -p "$folder/avd/tuto.avd"
    printf 'avd.ini.encoding=UTF-8\npath=%s\ntarget=android-36\n' "$(cd "$folder" && pwd)/avd/tuto.avd" > "$folder/avd/tuto.ini"
    printf '%s\n' AvdId=tuto abi.type=arm64-v8a hw.cpu.arch=arm64 hw.cpu.ncore=4 hw.ramSize=4096 vm.heapSize=512 disk.dataPartition.size=6G \
      hw.lcd.width=1080 hw.lcd.height=2280 hw.lcd.density=420 hw.gpu.enabled=yes hw.gpu.mode=host hw.keyboard=yes hw.mainKeys=no hw.audioOutput=no \
      image.sysdir.1=system-images/android-36/google_apis/arm64-v8a/ tag.id=google_apis PlayStore.enabled=false fastboot.forceColdBoot=yes > "$folder/avd/tuto.avd/config.ini"
  fi
  if adb get-state > /dev/null 2>&1; then
    mine || { echo "emulator-$port n'est pas le téléphone de tournage : choisir un autre PORT."; exit 1; }
  else
    ANDROID_AVD_HOME="$(cd "$folder" && pwd)/avd" ANDROID_SDK_ROOT=$sdk nohup "$sdk/emulator/emulator" -avd tuto -port "$port" -no-window -no-audio -no-boot-anim -no-snapshot -gpu host -memory 4096 > "$folder/emulateur.txt" 2>&1 &
    adb wait-for-device; until [ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ]; do sleep 1; done
    if [ "$(adb shell getprop persist.sys.locale | tr -d '\r')" != fr-FR ]; then
      adb root > /dev/null; sleep 2; adb wait-for-device
      adb shell "setprop persist.sys.locale fr-FR; stop; sleep 1; start"; sleep 8
      until adb shell pm path android > /dev/null 2>&1 && adb shell dumpsys window | grep -q mCurrentFocus; do sleep 1; done; sleep 6
    fi
  fi
  [ -z "$app" ] || adb install -r -g "$app" | tail -1
  adb shell settings put global sysui_demo_allowed 1
  for step in "enter" "clock -e hhmm 2030" "network -e wifi show -e level 4 -e fully true" "network -e mobile hide" "battery -e level 100 -e plugged false" "notifications -e visible false"; do
    adb shell am broadcast -a com.android.systemui.demo -e command $step > /dev/null
  done
  adb shell am force-stop $id
  adb shell am start -W -n $id/.MainActivity > /dev/null
  adb forward tcp:8786 tcp:8787 > /dev/null
  echo "emulator-$port";;
fin)
  ! mine || adb emu kill || true
  [ ! -f "$folder/iphone.id" ] || { xcrun simctl shutdown "$(cat "$folder/iphone.id")" 2> /dev/null || true; xcrun simctl delete "$(cat "$folder/iphone.id")"; rm "$folder/iphone.id"; }
  sleep 3; rm -rf "$folder/avd";;
*) sed -n 2,6p "$0"; exit 1;;
esac
