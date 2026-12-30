#!/usr/bin/env bash
# Emulator check that UI buttons open the features they name.
# Run after scripts/android_dev.sh install with an emulator attached.
# Flow: launch app -> EEG/RGB tab -> "SEAL ATLAS + ODM TO CODEX" -> "OPEN BLOCKMIND DASHBOARD" -> dashboard shown
#       -> back closes it -> Tunnel tab "16:9 STAGE" toggle flips its label.
set -uo pipefail

PKG="${PKG:-com.aistudio.sy4eeg.vqkxmr}"
XML=/sdcard/ui_check.xml
OUT="${UI_CHECK_OUT:-ci-logs/ui}"
mkdir -p "$OUT"
fail=0
step=0

# Screen size drives the scroll gesture (emulator default is not 1080x1920).
size="$(adb shell wm size | tr -d '\r' | awk -F': ' '/Override/{o=$2} /Physical/{p=$2} END{print (o?o:p)}')"
W="${size%x*}"; H="${size#*x}"
[ -n "$W" ] && [ -n "$H" ] || { W=1080; H=1920; }
SX=$((W / 2)); SY1=$((H * 75 / 100)); SY2=$((H * 35 / 100))
echo "Screen ${W}x${H}, scroll ${SX},${SY1} -> ${SX},${SY2}"

dump() {
  local i
  for i in 1 2 3 4; do
    if adb shell uiautomator dump --compressed "$XML" >/dev/null 2>&1; then
      adb shell cat "$XML" | tr -d '\r'
      return 0
    fi
    sleep 2
  done
  return 1
}

# Prints "x y" for the centre of the first node whose text contains $2.
# A leading "=" means the text must match exactly.
center_of() {
  local xml="$1" needle="$2" pat
  if [ "${needle#=}" != "$needle" ]; then pat="text=\"${needle#=}\""; else pat="$needle"; fi
  printf '%s' "$xml" | tr '>' '\n' | grep -F "text=\"" | grep -F -- "$pat" | head -1 |
    sed -n 's/.*bounds="\[\([0-9]*\),\([0-9]*\)\]\[\([0-9]*\),\([0-9]*\)\]".*/\1 \2 \3 \4/p' |
    awk '{ printf "%d %d\n", ($1+$3)/2, ($2+$4)/2 }'
}

# Swipes up inside the tallest vertical ScrollView (the HUD deck), falling back
# to the screen-sized gesture when none is found.
scroll_deck() {
  local b
  b="$(printf '%s' "$1" | tr '>' '\n' | grep 'scrollable="true"' | grep 'class="android.widget.ScrollView"' |
    sed -n 's/.*bounds="\[\([0-9]*\),\([0-9]*\)\]\[\([0-9]*\),\([0-9]*\)\]".*/\1 \2 \3 \4/p' |
    awk '{ print ($4-$2), $0 }' | sort -rn | head -1 | cut -d' ' -f2-)"
  if [ -n "$b" ]; then
    # shellcheck disable=SC2086
    set -- $b
    local x=$((($1 + $3) / 2)) y1=$(($4 - ($4 - $2) / 10)) y2=$(($2 + ($4 - $2) / 10))
    adb shell input swipe "$x" "$y1" "$x" "$y2" 500
  else
    adb shell input swipe "$SX" "$SY1" "$SX" "$SY2" 400
  fi
}

# Finds text $1, scrolling the main column up to $2 times. Prints "x y".
find_text() {
  local needle="$1" swipes="${2:-0}" n xml pos
  for ((n = 0; n <= swipes; n++)); do
    xml="$(dump)" || { echo "ERROR uiautomator dump failed" >&2; return 2; }
    pos="$(center_of "$xml" "$needle")"
    if [ -n "$pos" ]; then echo "$pos"; return 0; fi
    scroll_deck "$xml"
    sleep 1
  done
  return 1
}

tap_text() {
  local label="$1" swipes="${2:-0}" pos
  find_text "$label" "$swipes" >/dev/null || return 1
  # Let any scroll fling settle, then re-read the position: a tap during a
  # fling only stops the scroll and never reaches the button.
  sleep 1.5
  pos="$(find_text "$label" 0)" || return 1
  # shellcheck disable=SC2086
  adb shell input tap $pos
  sleep 2
}

check() {
  local name="$1"; shift
  step=$((step + 1))
  if "$@"; then echo "PASS $name"; else
    echo "FAIL $name"; fail=1
    dump > "$OUT/step${step}.xml" 2>/dev/null || true
    adb exec-out screencap -p > "$OUT/step${step}.png" 2>/dev/null || true
    printf '%s\n' "--- visible text at step $step:"; tr '>' '\n' < "$OUT/step${step}.xml" | sed -n 's/.*text="\([^"]\+\)".*/  \1/p' | head -40
  fi
}

adb shell am force-stop "$PKG" || true
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null
sleep 8

check "EEG/RGB tab opens" tap_text "=EEG/RGB" 0
# The confirmation toast lasts ~2.6s, so dump straight after the tap.
seal_and_confirm() {
  local pos attempt i
  find_text "SEAL ATLAS + ODM TO CODEX" 60 >/dev/null || return 1
  for attempt in 1 2; do
    sleep 1.5
    pos="$(find_text "SEAL ATLAS + ODM TO CODEX" 0)" || return 1
    # shellcheck disable=SC2086
    adb shell input tap $pos
    # Sealing twice is harmless; poll a few quick dumps for the toast.
    for i in 1 2 3; do
      sleep 0.3
      dump | grep -q "Sealed Atlas" && return 0
    done
    echo "  seal toast not seen on attempt $attempt" >&2
  done
  return 1
}
check "Seal Atlas + ODM to Codex button runs the seal" seal_and_confirm
check "Open BlockMind dashboard button found and tapped" tap_text "OPEN BLOCKMIND DASHBOARD" 40
check "BlockMind dashboard is shown" find_text "SY4-EEG // BLOCKMIND DASHBOARD" 0

adb shell input keyevent KEYCODE_BACK
sleep 2
dashboard_closed() { ! find_text "SY4-EEG // BLOCKMIND DASHBOARD" 0 >/dev/null; }
check "Back closes the dashboard" dashboard_closed


check "Tunnel tab opens" tap_text "=TUNNEL" 0
stage_label_before=""
# Scroll until the toggle is visible under either label, then read its state
# without scrolling further (scrolling past it hides it from the next dump).
if find_text "16:9 STAGE" 40 >/dev/null && dump | grep -q "16:9 STAGE ON"; then
  stage_label_before="on"
fi
check "16:9 stage toggle tapped" tap_text "16:9 STAGE" 0
stage_flipped() {
  sleep 1
  if [ "$stage_label_before" = "on" ]; then find_text "SHOW 16:9 STAGE" 3 >/dev/null
  else find_text "16:9 STAGE ON" 3 >/dev/null; fi
}
check "16:9 stage toggle changes state" stage_flipped

if adb shell pidof "$PKG" >/dev/null; then echo "PASS app still running"; else echo "FAIL app died during UI check"; fail=1; fi
if adb logcat -d -b crash | grep -q "$PKG"; then echo "FAIL crash logged"; fail=1; else echo "PASS no crash logged"; fi

exit $fail
