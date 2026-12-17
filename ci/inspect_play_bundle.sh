#!/usr/bin/env bash
# Verify the actual AAB base-module metadata; never infer it from export options.
set -euo pipefail

aab="${1:?Usage: inspect_play_bundle.sh BUNDLE.AAB [export_presets.cfg]}"
presets="${2:-export_presets.cfg}"
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
java="${JAVA_HOME:+$JAVA_HOME/bin/}java"
version=1.18.2
# Official google/bundletool release asset digest (tag 1.18.2).
bundletool_sha=378b5434cd1378bef6b2bc527b8c7f0ff2584b273830335bce54d6d0813c8584
work="$(mktemp -d "${RUNNER_TEMP:-/tmp}/marble-bundle.XXXXXXXX")"
trap 'rm -rf -- "$work"' EXIT
[[ -s "$aab" && -r "$presets" ]] || { echo 'Missing AAB or export preset' >&2; exit 1; }

# An already downloaded JAR is permitted for offline development, but it
# must match the same release pin. Nothing else can be executed as bundletool.
if [[ -n "${MARBLE_BUNDLETOOL_JAR:-}" ]]; then
  cp -- "$MARBLE_BUNDLETOOL_JAR" "$work/tool.jar"
else
  curl --proto '=https' --proto-redir '=https' --fail --silent --show-error --location \
    --retry 3 --connect-timeout 15 --max-time 120 \
    --output "$work/tool.jar" \
    "https://github.com/google/bundletool/releases/download/$version/bundletool-all-$version.jar"
fi
printf '%s  %s\n' "$bundletool_sha" "$work/tool.jar" | sha256sum --check --status || {
  echo 'Bundletool SHA-256 does not match the official release pin' >&2; exit 1;
}

"$java" -jar "$work/tool.jar" validate --bundle="$aab" >&2
"$java" -jar "$work/tool.jar" dump manifest --bundle="$aab" --module=base > "$work/manifest.xml"
python3 "$script_dir/inspect_play_manifest.py" "$work/manifest.xml" "$presets" "$aab"
