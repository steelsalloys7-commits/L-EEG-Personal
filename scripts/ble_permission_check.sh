#!/usr/bin/env bash
# Emulator check for BLE scan permissions on Android 11 and older (API <= 30).
# Run after scripts/android_dev.sh install with an emulator attached.
# Verifies: location permissions are requested, can be granted at runtime,
# and the app launches and stays alive with them granted.
set -euo pipefail

PKG="${PKG:-com.aistudio.sy4eeg.vqkxmr}"
api="$(adb shell getprop ro.build.version.sdk | tr -d '\r')"
echo "Device API level: $api, package: $PKG"
fail=0

dump="$(adb shell dumpsys package "$PKG" | tr -d '\r')"
requested="$(printf '%s\n' "$dump" | sed -n '/requested permissions:/,/install permissions:/p')"

for perm in ACCESS_FINE_LOCATION ACCESS_COARSE_LOCATION; do
  if [ "$api" -le 30 ]; then
    if printf '%s\n' "$requested" | grep -q "android.permission.$perm"; then
      echo "PASS requested: $perm"
    else
      echo "FAIL not requested on API $api: $perm"; fail=1
    fi
  fi
done

if [ "$api" -le 30 ]; then
  adb shell pm grant "$PKG" android.permission.ACCESS_FINE_LOCATION
  adb shell pm grant "$PKG" android.permission.ACCESS_COARSE_LOCATION
  granted="$(adb shell dumpsys package "$PKG" | tr -d '\r')"
  if printf '%s\n' "$granted" | grep -q "android.permission.ACCESS_FINE_LOCATION: granted=true"; then
    echo "PASS runtime grant: ACCESS_FINE_LOCATION"
  else
    echo "FAIL runtime grant: ACCESS_FINE_LOCATION"; fail=1
  fi
fi

adb logcat -c || true
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null
sleep 8
if adb shell pidof "$PKG" >/dev/null; then
  echo "PASS app running after launch"
else
  echo "FAIL app not running after launch"; fail=1
fi
if adb logcat -d -b crash | grep -q "$PKG"; then
  echo "FAIL crash logged for $PKG"; adb logcat -d -b crash | tail -40; fail=1
else
  echo "PASS no crash logged"
fi

exit $fail
