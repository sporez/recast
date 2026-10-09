#!/bin/zsh
# Runs the opt-in screen tour (RecastUITests/ScreenTourTests) on the pinned simulator and
# exports its screenshots as PNGs.
#
# Usage: scripts/screen-tour.sh <label> [light|dark] [content-size]
#   content-size: a simctl content size, e.g. large (default) or accessibility-extra-large
# Output: .artifacts/ux-pass/<label>/NN-name.png
#
# Needs a TMDB key saved in Recast on the simulator (paste it into Account once).
set -euo pipefail

label=${1:?usage: scripts/screen-tour.sh <label> [light|dark] [content-size]}
appearance=${2:-dark}
content_size=${3:-large}
sim=${RECAST_SIM:-D01F04B0-56A7-4235-9806-AA72B45EB87D}

root=${0:A:h:h}
out="$root/.artifacts/ux-pass/$label"
result="$root/.artifacts/ux-pass/results/tour-$label.xcresult"
log="$root/.artifacts/ux-pass/logs/tour-$label.log"
mkdir -p "$out" "${result:h}" "${log:h}"
rm -rf "$result"

xcrun simctl boot "$sim" 2>/dev/null || true
xcrun simctl ui "$sim" appearance "$appearance"
xcrun simctl ui "$sim" content_size "$content_size"
trap 'xcrun simctl ui "$sim" content_size large' EXIT

cd "$root/recast"
TEST_RUNNER_RECAST_SCREEN_TOUR=1 xcodebuild test \
  -workspace recast.xcworkspace -scheme Recast \
  -destination "id=$sim" -derivedDataPath .derivedData \
  -only-testing:RecastUITests/ScreenTourTests \
  -collect-test-diagnostics never \
  -resultBundlePath "$result" > "$log" 2>&1 || {
    echo "Screen tour failed; see $log"
    grep -E "error:|skipped|Skip" "$log" | tail -5
    exit 1
  }

if grep -q "No TMDB key in this simulator" "$log"; then
  echo "Main tour skipped: no TMDB key in the simulator (paste one into Recast → Account). Settings tour still ran."
fi

tmp=$(mktemp -d)
xcrun xcresulttool export attachments --path "$result" --output-path "$tmp" >/dev/null
python3 - "$tmp" "$out" <<'PY'
import json, re, shutil, sys, pathlib
src, dst = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
manifest = json.loads((src / "manifest.json").read_text())
count = 0
for test in manifest:
    for att in test.get("attachments", []):
        name = att.get("suggestedHumanReadableName", att["exportedFileName"])
        name = re.sub(r"_\d+_[0-9A-Fa-f-]{36}(?=\.\w+$)", "", name)
        shutil.copy(src / att["exportedFileName"], dst / name)
        count += 1
print(f"{count} screenshots → {dst}")
PY
rm -rf "$tmp"
