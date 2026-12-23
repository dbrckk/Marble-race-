#!/usr/bin/env bash
# Test-only x86_64 Gradle APK. Never an AAB, release signer or distributable.
set -euo pipefail
cd "${GITHUB_WORKSPACE:-.}"
apk="$PWD/build/marble-api36-smoke.apk"
pkg="com.dbrckk.marble_race.api36qa"
case "${1:-}" in
  sdk)
    : "${ANDROID_HOME:?Android SDK root is required}"
    manager="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"
    packages=(
      'platforms;android-36' 'build-tools;36.0.0' 'platform-tools'
      'emulator' 'system-images;android-36;google_apis;x86_64'
    )
    mkdir -p build
    sdk_log=build/android16-sdk-install.txt
    : > "$sdk_log"
    # The runner still creates/boots the AVD and executes the smoke test.
    # Preinstall its exact packages here so a transient corrupt SDK archive
    # never gets misreported as a Back/Resume test failure. A successful
    # sdkmanager exit alone is not enough: some ZIP failures are warnings.
    for attempt in 1 2 3; do
      echo "API 36 SDK install attempt $attempt/3" | tee -a "$sdk_log"
      attempt_log="build/android16-sdk-attempt-$attempt.txt"
      if timeout 240s "$manager" --sdk_root="$ANDROID_HOME" --install "${packages[@]}" 2>&1 | tee "$attempt_log" &&
          ! grep -Eiq 'unknown archive|error on zipfile|not in gzip format|error occurred while preparing SDK package' "$attempt_log" &&
          [[ -x "$ANDROID_HOME/emulator/emulator" && -x "$ANDROID_HOME/platform-tools/adb" &&
             -x "$ANDROID_HOME/build-tools/36.0.0/aapt" && -s "$ANDROID_HOME/platforms/android-36/android.jar" &&
             -s "$ANDROID_HOME/system-images/android-36/google_apis/x86_64/system.img" ]]; then
        # The SDK is installed. A missing host library is not a download
        # failure; log the runtime error and do not retry the same packages.
        if ! timeout 15s "$ANDROID_HOME/emulator/emulator" -version 2>&1 | tee -a "$attempt_log" "$sdk_log"; then
          echo 'ANDROID36_EMULATOR_RUNTIME_FAIL: installed emulator could not run its version check' | tee -a "$sdk_log" >&2
          exit 1
        fi
        echo 'ANDROID36_SDK_PREFLIGHT_PASS: emulator binary, tools and API 36 google_apis x86_64 image present' | tee -a "$sdk_log"
        exit 0
      fi
      echo "API 36 SDK install attempt $attempt failed verification; see $attempt_log" | tee -a "$sdk_log"
      if (( attempt < 3 )); then sleep "$((attempt * 4))"; fi
    done
    echo 'ANDROID36_SDK_PREFLIGHT_FAIL: no emulator boot or app smoke was attempted' | tee -a "$sdk_log" >&2
    exit 1
    ;;
  build)
    bin="$PWD/Godot_v4.5.1-stable_linux.x86_64"
    mkdir -p build "$HOME/.config/godot" android/build
    unzip -p templates.tpz templates/android_source.zip > "$RUNNER_TEMP/android-source.zip"
    mkdir -p "$HOME/.local/share/godot/export_templates/4.5.1.stable"
    unzip -p templates.tpz templates/android_debug.apk > "$HOME/.local/share/godot/export_templates/4.5.1.stable/android_debug.apk"
    unzip -q "$RUNNER_TEMP/android-source.zip" -d android/build
    echo '4.5.1.stable' > android/.build_version
    touch android/build/.gdignore
    python3 ci/android_play_back.py android/build/AndroidManifest.xml
    cp .github/qa/android16_back.gd android16_back_qa.gd
    python3 - <<'PY'
from pathlib import Path
import re
wrapper = Path("android/build/gradle/wrapper/gradle-wrapper.properties")
properties = wrapper.read_text()
# The default 10 s network read timeout failed while fetching the pinned
# wrapper distribution. Extend it for this QA package only.
properties, count = re.subn(r"(?m)^networkTimeout=.*$", "networkTimeout=60000", properties)
if count == 0:
    properties = properties.rstrip() + "\nnetworkTimeout=60000\n"
elif count != 1:
    raise SystemExit("Unexpected duplicate Gradle networkTimeout")
wrapper.write_text(properties)
p = Path("android/build/config.gradle")
s = p.read_text()
for key in ("compileSdk", "targetSdk"):
    s, count = re.subn(r"(?m)^(\s*" + key + r"\s*:\s*)\d+",
                       lambda m: m[1] + "36", s, count=1)
    if count != 1:
        raise SystemExit("SDK declaration not found: " + key)
p.write_text(s)
p = Path("project.godot")
s = p.read_text().rstrip()
if re.search(r"(?m)^\[autoload\]$", s):
    raise SystemExit("add QA autoload without replacing existing autoloads")
p.write_text(s + '\n\n[autoload]\nAndroidBackQa="*res://android16_back_qa.gd"\n')
p = Path("export_presets.cfg")
s = p.read_text()
changes = (
    ("gradle_build/use_gradle_build=false",
     'gradle_build/use_gradle_build=true\ngradle_build/target_sdk="36"'),
    ("architectures/arm64-v8a=true", "architectures/arm64-v8a=false"),
    ("architectures/x86_64=false", "architectures/x86_64=true"),
    ('package/unique_name="com.dbrckk.marble_race"',
     'package/unique_name="com.dbrckk.marble_race.api36qa"'),
)
for before, after in changes:
    if before not in s:
        raise SystemExit("debug preset changed: " + before)
    s = s.replace(before, after, 1)
p.write_text(s)
PY
    key="$RUNNER_TEMP/android36-ephemeral.jks"
    keytool -genkeypair -noprompt -keystore "$key" -alias androiddebugkey \
      -keyalg RSA -keysize 2048 -validity 2 -storepass android -keypass android \
      -dname "CN=API36 Smoke Test,O=CI"
    cat > "$HOME/.config/godot/editor_settings-4.5.tres" <<EOF
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$ANDROID_HOME"
export/android/java_sdk_path = "$JAVA_HOME"
export/android/debug_keystore = "$key"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
EOF
    "$bin" --headless --editor --path . --import
    if "$bin" --headless --path . --export-debug Android "$apk" 2>&1 | tee build/android16-export.txt; then
      :
    else
      status=$?
      # Retry once after a pause for explicit upstream throttling only.
      # Never accept a partial APK or hide an unrelated Gradle error.
      if ! grep -Eq 'Received status code 429 from server|HTTP[^[:space:]]* 429 Too Many Requests' build/android16-export.txt; then
        exit "$status"
      fi
      echo "API 36 QA artifact: repository throttled dependency download; retry once after 60s" | tee -a build/android16-export.txt
      rm -f -- "$apk"
      sleep 60
      "$bin" --headless --path . --export-debug Android "$apk" 2>&1 | tee -a build/android16-export.txt
    fi
    aapt="$ANDROID_HOME/build-tools/36.0.0/aapt"
    "$aapt" dump badging "$apk" > build/android16-badging.txt
    grep -Fq "package: name='$pkg'" build/android16-badging.txt
    grep -Fxq "targetSdkVersion:'36'" build/android16-badging.txt
    grep -Fq "native-code: 'x86_64'" build/android16-badging.txt
    ;;
  smoke)
    # Do not change any setting on a handset. This script owns a CI emulator.
    source ci/android_emulator_ready.sh
    wait_for_ci_emulator 36 build/android16-framework.txt
    cutout="com.android.internal.display.cutout.emulation.tall"
    immersive="$(adb shell settings --user 0 get secure immersive_mode_confirmations | tr -d '\r')"
    [[ -z "$immersive" || "$immersive" == null || "$immersive" == confirmed ]]
    # Capture the disposable VM's current rotation policy before touching it.
    user_rotation="$(adb shell wm user-rotation | tr -d '\r')"
    fixed_rotation="$(adb shell wm fixed-to-user-rotation | tr -d '\r')"
    [[ "$user_rotation" == free || "$user_rotation" =~ ^lock[[:space:]][0-3]$ ]]
    [[ "$fixed_rotation" =~ ^(default|disabled|enabled|enabled_if_no_auto_rotation)$ ]]
    cleanup() {
      adb shell dumpsys window > build/android16-windows.txt || true
      adb exec-out screencap -p > build/android16-final.png || true
      adb logcat -d > build/android16-logcat.txt || true
      adb shell cmd overlay disable --user 0 "$cutout" || true
      adb shell wm size reset || true
      adb shell wm fixed-to-user-rotation "$fixed_rotation" || true
      if [[ "$user_rotation" == free ]]; then
        adb shell wm user-rotation free || true
      else
        adb shell wm user-rotation lock "${user_rotation#lock }" || true
      fi
      if [[ "$immersive" == null || -z "$immersive" ]]; then
        adb shell settings --user 0 delete secure immersive_mode_confirmations || true
      else
        adb shell settings --user 0 put secure immersive_mode_confirmations "$immersive" || true
      fi
    }
    trap cleanup EXIT
    # Fresh Android 16 shows an OS “Viewing full screen / Got it” tutorial
    # which owns touch focus. Pre-acknowledge it only on this disposable VM.
    adb shell settings --user 0 put secure immersive_mode_confirmations confirmed
    [[ "$(adb shell settings --user 0 get secure immersive_mode_confirmations | tr -d '\r')" == confirmed ]]
    # Phone-shaped 16:9 drawable instead of hiding the notch inside a letterbox.
    adb shell wm size 720x1280
    adb shell cmd overlay enable-exclusive --user 0 --category "$cutout"
    adb shell cmd overlay list --user 0 android | tr -d '\r' > build/android16-overlays.txt
    grep -Fxq "[x] $cutout" build/android16-overlays.txt
    # This gate tests foreground Back under a real cutout, not cold-launch
    # rotation. Settle the VM in landscape before creating the GL surface;
    # slow runners previously relaunched Godot during initial rotation.
    adb shell wm user-rotation lock 1
    adb shell wm fixed-to-user-rotation enabled
    adb install --no-streaming "$apk"
    # Wait specifically for the configuration work this test triggered.
    # A device-wide barrier can stall on unrelated Google Play services
    # (observed before the game ever launched). Keep the overlay check
    # strict without requiring those background queues to drain.
    if ! {
      timeout 25s adb shell am wait-for-broadcast-dispatch \
        -a android.intent.action.OVERLAY_CHANGED &&
      timeout 15s adb shell am wait-for-broadcast-dispatch \
        -a android.intent.action.CONFIGURATION_CHANGED
    } > build/android16-broadcasts.txt 2>&1; then
      cat build/android16-broadcasts.txt >&2
      echo 'ANDROID36_DISPLAY_BROADCAST_FAIL: did not start or test the game' >&2
      exit 1
    fi
    stable_landscape=0
    for attempt in {1..20}; do
      adb shell dumpsys window displays | tr -d '\r' > build/android16-displays.txt
      if grep -Eq 'cur=1280x720([[:space:]]|$)' build/android16-displays.txt &&
          grep -Eq '^[[:space:]]*mCurrentRotation=ROTATION_90([[:space:]]|$)' build/android16-displays.txt &&
          grep -Eq 'DisplayCutout\{insets=Rect\(([1-9][0-9]*, [0-9]+ - [0-9]+|[0-9]+, [0-9]+ - [1-9][0-9]*), [0-9]+\)' build/android16-displays.txt; then
        stable_landscape=$((stable_landscape+1))
        if [[ "$stable_landscape" -ge 2 ]]; then break; fi
      else
        stable_landscape=0
      fi
      sleep 1
    done
    if [[ "$stable_landscape" -lt 2 ]]; then
      echo "Android 16 CI display did not settle with its landscape cutout before launch" >&2
      grep -E 'cur=|mCurrentRotation=|DisplayCutout\{insets=' build/android16-displays.txt >&2 || true
      exit 1
    fi
    adb logcat -c
    activity="$(sed -n "s/^launchable-activity: name='\([^']*\)'.*/\1/p" build/android16-badging.txt)"
    [[ "$activity" =~ ^[.a-zA-Z0-9_]+$ ]]
    adb shell am start -W -n "$pkg/$activity"
    wait_marker() {
      local marker="$1" line logs
      for ((i=0;i<80;i++)); do
        logs="$(adb logcat -d -s godot:I | tr -d '\r')"
        line="$(sed -n "s/.*: ${marker}\(.*\)$/\1/p" <<< "$logs" | tail -1)"
        if [[ -n "$line" ]]; then printf '%s\n' "$line"; return; fi
        if grep -Eq ": ${marker}$" <<< "$logs"; then return; fi
        if grep -q 'ERROR: MR36:' <<< "$logs"; then return 1; fi
        sleep 1
      done
      echo "Missing marker $marker" >&2
      return 1
    }
    await_game_focus() {
      local phase="$1" focus original_pid current_pid launcher_recovered=0
      original_pid="$(adb shell pidof "$pkg" | tr -d '\r')"
      [[ "$original_pid" =~ ^[0-9]+$ ]] || return 1
      for attempt in {1..20}; do
        adb shell dumpsys window | tr -d '\r' > "build/android16-focus-$phase.txt"
        focus="$(grep -F 'mCurrentFocus=' "build/android16-focus-$phase.txt" || true)"
        if [[ "$focus" == *"$pkg/"* && "$focus" != *"ImmersiveModeConfirmation"* ]]; then
          current_pid="$(adb shell pidof "$pkg" | tr -d '\r')"
          [[ "$current_pid" == "$original_pid" ]]
          return
        fi
        # The stock Pixel launcher can ANR during the emulator's initial
        # landscape/cutout setup and put its dialog over the healthy game.
        # Recover only before the very first tap and only for that package.
        # Never dismiss an app ANR, restart the game or recover focus after Back.
        if [[ "$phase" == start && "$launcher_recovered" == 0 &&
              "$focus" =~ Application\ Not\ Responding:\ com\.google\.android\.apps\.nexuslauncher\}[[:space:]]*$ ]]; then
          current_pid="$(adb shell pidof "$pkg" | tr -d '\r')"
          [[ "$current_pid" == "$original_pid" ]] || return 1
          cp "build/android16-focus-$phase.txt" build/android16-launcher-anr-focus.txt
          adb logcat -d > build/android16-launcher-anr-logcat.txt
          echo 'ANDROID36_LAUNCHER_ANR_RECOVERY: stopping the blocked CI launcher before the first tap' >&2
          adb shell am force-stop --user 0 com.google.android.apps.nexuslauncher
          launcher_recovered=1
        fi
        sleep 1
      done
      echo "System window owns touch focus ($phase): $focus" >&2
      return 1
    }
    retry_cutout_interrupted_launch() {
      local log=build/android16-first-start-logcat.txt initial_pid old_log
      # In slow CI boots, enabling the tall cutout can recreate the very
      # first activity before its Godot render thread starts. Retry only
      # that identified interruption, not an actual Back/test assertion.
      adb logcat -d > "$log"
      initial_pid="$(awk -v prefix="$pkg/" '$7=="Start" && $8=="proc" && split($9,s,":")==2 && index(s[2],prefix)==1 {print s[1]}' "$log" | head -1)"
      [[ "$initial_pid" =~ ^[0-9]+$ ]] || return 1
      [[ -z "$(adb shell pidof "$pkg" 2>/dev/null | tr -d '\r' || true)" ]] || return 1
      old_log="$(awk -v pid="$initial_pid" '$3==pid' "$log")"
      grep -Eq 'assets added:.*DisplayCutoutEmulationTall' <<< "$old_log" || return 1
      # Godot may start its render thread then tear it down before QA is
      # ready. The process must be gone, and the same PID must show the
      # cutout update and both ends of that explicit Activity teardown.
      if ! grep -Fq 'Condition "!_start_success" is true.' <<< "$old_log"; then
        awk '
          /ActivityThread: assets added:.*DisplayCutoutEmulationTall/ { overlay = NR }
          /GodotActivity: Destroying GodotActivity/ && overlay { destroyed = NR }
          /GodotActivity: Force quitting Godot instance/ && destroyed { quit = NR }
          END { exit !(overlay && destroyed > overlay && quit > destroyed) }
        ' <<< "$old_log" || return 1
      fi
      if grep -Eq 'FATAL EXCEPTION|SIGSEGV|SCRIPT ERROR|ERROR: MR36:|: MR36_START' <<< "$old_log"; then
        return 1
      fi
      echo 'ANDROID36_CUTOUT_LAUNCH_RETRY: overlay interrupted the first launch before QA was ready' >&2
      adb logcat -c
      adb shell am start -W -n "$pkg/$activity" >&2
    }
    tap_marker() {
      local x y extra point
      if ! point="$(wait_marker "$1")"; then
        [[ "$1" == MR36_START ]] && retry_cutout_interrupted_launch || return 1
        point="$(wait_marker "$1")" || return 1
      fi
      read -r x y extra <<< "$point"
      [[ "$x" =~ ^[0-9]+$ && "$y" =~ ^[0-9]+$ && -z "${extra:-}" ]]
      await_game_focus start
      adb exec-out screencap -p > build/android16-before-start.png
      adb shell input tap "$x" "$y"
    }
    tap_marker MR36_START
    wait_marker MR36_RACING
    pid="$(adb shell pidof "$pkg" | tr -d '\r')"
    [[ "$pid" =~ ^[0-9]+$ ]]
    await_game_focus before-back
    adb shell input keyevent KEYCODE_BACK
    point="$(wait_marker MR36_RESUME)"
    adb shell dumpsys activity activities | tr -d '\r' > build/android16-paused-activity.txt
    grep -E 'topResumedActivity|mResumedActivity' build/android16-paused-activity.txt | grep -Fq "$pkg/"
    [[ "$(adb shell pidof "$pkg" | tr -d '\r')" == "$pid" ]]
    read -r x y extra <<< "$point"
    [[ "$x" =~ ^[0-9]+$ && "$y" =~ ^[0-9]+$ && -z "${extra:-}" ]]
    await_game_focus resume
    adb shell input tap "$x" "$y"
    wait_marker ANDROID36_BACK_PASS
    adb logcat -d -s godot:I | grep -F 'ANDROID36_BACK_PASS:' > build/android16-proof.txt
    cat build/android16-proof.txt
    ;;
  *) echo "Use: $0 sdk | build | smoke" >&2; exit 2 ;;
esac
