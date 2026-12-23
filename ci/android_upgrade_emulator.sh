#!/usr/bin/env bash
set -euo pipefail
mode="${1:?usage: android_upgrade_emulator.sh preflight|install}"
pkg=com.dbrckk.marble_race
base_apk=build/upgrade-a.apk
updated_apk=build/upgrade-b.apk
tools="$ANDROID_HOME/build-tools/35.0.0"

identity() {
  local apk="$1" badging code cert
  "$tools/apksigner" verify --verbose "$apk" >/dev/null
  badging="$("$tools/aapt" dump badging "$apk" | sed -n '/^package:/p')"
  [[ "$badging" == *"name='$pkg'"* ]] || { echo "Wrong package: $badging" >&2; return 1; }
  code="$(sed -n "s/.*versionCode='\([0-9][0-9]*\)'.*/\1/p" <<< "$badging")"
  cert="$("$tools/apksigner" verify --print-certs "$apk" | sed -n 's/^Signer #1 certificate SHA-256 digest: //p')"
  [[ "$code" =~ ^[0-9]+$ && "$cert" =~ ^[0-9a-fA-F]{64}$ ]] || return 1
  printf '%s %s\n' "$code" "$cert"
}

test -s "$base_apk" && test -s "$updated_apk"
read -r code_a cert_a < <(identity "$base_apk")
read -r code_b cert_b < <(identity "$updated_apk")
[[ "$cert_a" == "$cert_b" && "$code_b" -gt "$code_a" ]] || {
  echo "Upgrade blocked: certificates differ or version does not increase" >&2
  exit 1
}
printf 'Package: %s\nA code: %s\nB code: %s\nCert SHA256: %s\n' "$pkg" "$code_a" "$code_b" "$cert_a" | tee build/upgrade-identity.txt
if [[ "$mode" == preflight ]]; then
  echo "ANDROID_UPGRADE_PREFLIGHT_PASS: same certificate, ascending version, same package"
  exit 0
fi
[[ "$mode" == install ]] || exit 2

capture_failure() {
  local result=$?
  if (( result != 0 )); then
    {
      adb shell "run-as $pkg ls -l files" || true
      adb shell dumpsys activity exit-info "$pkg" || true
      adb shell dumpsys activity activities | grep -Ei 'mResumedActivity|topResumedActivity' || true
      adb shell dumpsys window | grep -E 'mCurrentFocus=|mFocusedApp=' || true
      adb logcat -d -b main -b system -b crash || true
    } > build/android-upgrade-logcat.txt 2>&1
    adb exec-out screencap -p > build/android-upgrade-screen.png || true
  fi
}
trap capture_failure EXIT

android_home_roundtrip() {
  local activity="$1" visible until=$((SECONDS + 25)) stable=0
  printf 'Android HOME: before background; pid=%s\n' "$(adb shell pidof "$pkg" | tr -d '\r' || true)"
  adb shell input keyevent KEYCODE_HOME
  while (( SECONDS < until )); do
    visible="$(adb shell dumpsys activity activities | grep -Ei 'mResumedActivity|topResumedActivity' || true)"
    if [[ -n "$visible" && "$visible" != *"$pkg/"* ]]; then
      stable=$((stable + 1))
      # The launcher can report itself resumed before its portrait surface
      # settles. Do not bounce immediately into the landscape game.
      if (( stable >= 4 )); then
        echo "Android HOME: launcher remained foreground for four polls; restoring activity"
        local result=0
        adb shell am start -W -n "$pkg/$activity" || result=$?
        if (( result != 0 )); then return "$result"; fi
        printf 'Android HOME: restore command returned; pid=%s\n' "$(adb shell pidof "$pkg" | tr -d '\r' || true)"
        return 0
      fi
    else
      stable=0
    fi
    sleep 1
  done
  echo "Android HOME did not leave the launcher stably in the foreground" >&2
  return 1
}

wait_for_game() {
  local phase="$1" apk="$2" proof activity timeout_seconds=240
  activity="$("$tools/aapt" dump badging "$apk" | sed -n "s/^launchable-activity: name='\([^']*\)'.*/\1/p")"
  [[ -n "$activity" ]] || { echo "No launcher activity in $apk" >&2; return 1; }
  adb shell am start -n "$pkg/$activity"
  local deadline=$((SECONDS + timeout_seconds)) tap_index=0 coords armed
  local backgrounded=false
  local -a tap_targets=(first-race pause-camera lifecycle-resume system-back back-resume race-details same-layout-retry)
  while (( SECONDS < deadline )); do
    if [[ "$phase" == seed && "$tap_index" == 1 && "$backgrounded" == false ]]; then
      armed="$(adb shell "run-as $pkg cat files/android-lifecycle-armed.txt" 2>/dev/null | tr -d '\r' || true)"
      if [[ "$armed" == armed ]]; then
        android_home_roundtrip "$activity" || return 1
        backgrounded=true
      fi
    fi
    if [[ "$phase" == seed && $tap_index -lt ${#tap_targets[@]} ]]; then
      if [[ "${tap_targets[tap_index]}" == system-back ]]; then
        armed="$(adb shell "run-as $pkg cat files/android-system-back.txt" 2>/dev/null | tr -d '\r' || true)"
        if [[ "$armed" == armed ]]; then
          adb shell input keyevent KEYCODE_BACK
          tap_index=$((tap_index + 1))
        fi
      else
        coords="$(adb shell "run-as $pkg cat files/android-${tap_targets[tap_index]}-tap.txt" 2>/dev/null | tr -d '\r' || true)"
        if [[ "$coords" =~ ^([0-9]+)\ ([0-9]+)$ ]]; then
          adb shell input tap "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}"
          tap_index=$((tap_index + 1))
        fi
      fi
    fi
    proof="$(adb shell "run-as $pkg cat files/android-upgrade-$phase.txt" 2>/dev/null | tr -d '\r' || true)"
    case "$proof" in
      pass) echo "Game confirmed the $phase phase"; return 0 ;;
      fail) echo "Game reported a failure during $phase" >&2; return 1 ;;
    esac
    sleep 2
  done
  echo "No game result for $phase after ${timeout_seconds}s (tap stage $tap_index; HOME restored: $backgrounded)" >&2
  adb logcat -d -s godot:V GLThread:W AndroidRuntime:E | tail -40 || true
  return 1
}

save_digests() {
  adb shell "run-as $pkg sh -c 'sha256sum files/marble_career.cfg files/marble_ghosts.cfg files/marble_ghosts_versioned.cfg files/marble_settings.cfg files/marble_friend_duel.cfg'" | tr -d '\r'
}

# The emulator runner can see boot_completed while system_server is
# still being replaced. Wait before mutating display settings or installing A.
source ci/android_emulator_ready.sh
wait_for_ci_emulator 30 build/android-upgrade-framework.txt

# Keep graphics work low when the Android system runs in software.
adb shell wm size 720x1280
adb shell wm density 240
adb logcat -G 4M || true
adb logcat -c
adb install --no-incremental "$base_apk"
wait_for_game seed "$base_apk"
adb logcat -d -s godot:V | grep -F "ANDROID_PACKAGED_ONLINE_PASS:"
adb logcat -d -s godot:V | grep -F "ANDROID_FIRST_RACE_PASS:"
adb logcat -d -s godot:V | grep -F "ANDROID_FIRST_CONTROLS_PASS:"
adb logcat -d -s godot:V | grep -F "ANDROID_HOME_RESUME_PASS:"
adb logcat -d -s godot:V | grep -F "ANDROID_SYSTEM_BACK_PASS:"
adb logcat -d -s godot:V | grep -F "ANDROID_PAUSE_CAMERA_PASS:"
adb logcat -d -s godot:V | grep -F "ANDROID_RACE_RECAP_PASS:"
adb logcat -d -s godot:V | grep -F "ANDROID_PACING_CONFIG_PASS:"
adb logcat -d -s godot:V | grep -F "ANDROID_CAREER_BACKUP_PASS:"
adb shell am force-stop "$pkg"
before="$(save_digests)"
if (( $(wc -l <<< "$before") != 5 )); then
  echo "Expected five save-file digests after running the first APK" >&2
  exit 1
fi

# Software emulators occasionally drop a streamed APK transfer with no
# PackageManager status. Retry only an unspecified transport failure, without
# uninstalling or bypassing the version, certificate and save checks above.
if install_update="$(adb install --no-incremental -r "$updated_apk" 2>&1)"; then
  printf '%s\n' "$install_update"
else
  printf '%s\n' "$install_update" >&2
  if grep -Eq 'INSTALL_(FAILED|PARSE_FAILED)|Failure[[:space:]]*\[' <<< "$install_update"; then
    exit 1
  fi
  echo "Upgrade transport did not return a PackageManager result; retrying once without streaming" >&2
  timeout 30s adb wait-for-device
  adb install --no-incremental --no-streaming -r "$updated_apk"
fi
actual="$(adb shell dumpsys package "$pkg" | sed -n "s/^[[:space:]]*versionCode=\([0-9][0-9]*\)[[:space:]].*/\1/p" | tr -d '\r')"
[[ "$actual" == "$code_b" ]] || { echo "Unexpected installed version: $actual" >&2; exit 1; }
[[ "$(save_digests)" == "$before" ]] || { echo "Saved files changed during installation" >&2; exit 1; }

wait_for_game verify "$updated_apk"
[[ "$(save_digests)" == "$before" ]] || { echo "Saved files changed on relaunch" >&2; exit 1; }
adb logcat -d -s godot:V | grep -F "ANDROID_GHOST_COMPATIBILITY_PASS:"
adb logcat -d -s godot:V | grep -F "ANDROID_DUEL_HISTORY_PASS:"
echo "ANDROID_UPGRADE_EMULATOR_PASS: the updated game loaded the career, ghost, duel and settings"

# Check the actual OS foreground activity, not only the GDScript return
# value. Never select a recipient or hand the synthetic invite to an app.
share_deadline=$((SECONDS + 60))
while (( SECONDS < share_deadline )); do
  share_proof="$(adb shell "run-as $pkg cat files/android-upgrade-duel-share.txt" 2>/dev/null | tr -d '\r' || true)"
  if [[ "$share_proof" == fail ]]; then
    adb logcat -d -s godot:V AndroidRuntime:E | grep -Ei 'DUEL_SHARE_QA|android_duel_share\.gd|createChooser|script error' | tail -24 || true
    echo "The game could not open the duel sharesheet" >&2
    exit 1
  fi
  resumed="$(adb shell dumpsys activity activities |
      grep -Ei 'mResumedActivity|topResumedActivity' || true)"
  if [[ "$share_proof" == pass ]] && [[ "$resumed" =~ ChooserActivity|ResolverActivity ]]; then
    adb shell input keyevent KEYCODE_BACK
    [[ "$(save_digests)" == "$before" ]] || { echo "Sharing altered saved files" >&2; exit 1; }
    adb logcat -d -s godot:V | grep -F "ANDROID_DUEL_CLIPBOARD_PASS:"
    adb logcat -d -s godot:V | grep -F "ANDROID_DUEL_CARD_PASS:"
    echo "ANDROID_DUEL_SHARE_PASS: invite preview, native chooser and unchanged saves"
    exit 0
  fi
  sleep 2
done
echo "The Android share chooser did not reach the foreground" >&2
exit 1
