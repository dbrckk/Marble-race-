#!/usr/bin/env bash
# Sourced by CI smoke scripts before touching WindowManager or app state.
wait_for_ci_emulator() {
  local api="$1" receipt="$2" attempt sample pid previous_pid="" stable=0
  local qemu
  qemu="$(timeout 5s adb shell 'getprop ro.boot.qemu; getprop ro.kernel.qemu' | tr -d '\r')" || return 1
  if ! grep -Fxq 1 <<< "$qemu"; then
    echo "Expected a disposable CI emulator" >&2
    return 1
  fi
  : > "$receipt"
  for ((attempt=1; attempt<=24; attempt++)); do
    if sample="$(timeout 5s adb shell '
      getprop ro.build.version.sdk
      getprop sys.boot_completed
      pidof system_server
      am get-current-user
      service check window
      service check package
      service check settings
    ' 2>&1 | tr -d '\r')"; then
      pid="$(sed -n '3p' <<< "$sample")"
      if [[ "$sample" == "$api"$'\n1\n'"$pid"$'\n0\nService window: found\nService package: found\nService settings: found' &&
            "$pid" =~ ^[0-9]+$ ]]; then
        if [[ "$pid" == "$previous_pid" ]]; then
          stable=$((stable + 1))
        else
          stable=1
          previous_pid="$pid"
        fi
      else
        stable=0
        previous_pid=""
      fi
    else
      stable=0
      previous_pid=""
    fi
    printf 'Sample %d, stable %d/3:\n%s\n' "$attempt" "$stable" "$sample" >> "$receipt"
    if (( stable == 3 )); then
      echo "ANDROID_EMULATOR_READY: API $api, framework services and system_server stable"
      return 0
    fi
    sleep 1
  done
  echo "ANDROID_EMULATOR_NOT_READY: API $api framework failed to settle before the game test" >&2
  tail -20 "$receipt" >&2
  return 1
}
