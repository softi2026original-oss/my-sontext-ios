#!/usr/bin/env bash
# Optional and separate from device IPA builds. Run on macOS with Xcode and an installed iOS simulator runtime.
set -euo pipefail
cd "$(dirname "$0")/.."
project="$PWD/Iney.xcodeproj"
results="$(python3 -c 'from pathlib import Path; import sys; print(Path(sys.argv[1]).resolve())' "${1:-dist/simulator}")"
mkdir -p "$results"
temp="$(mktemp -d)"
created=()
cleanup() {
  for udid in ${created[@]+"${created[@]}"}; do
    xcrun simctl shutdown "$udid" >/dev/null 2>&1 || true
    xcrun simctl delete "$udid" >/dev/null 2>&1 || true
  done
  rm -rf -- "$temp"
}
trap cleanup EXIT
xcrun simctl list runtimes -j | python3 -c '
import json,sys
for r in reversed(json.load(sys.stdin)["runtimes"]):
    if r.get("isAvailable") and r["identifier"].startswith("com.apple.CoreSimulator.SimRuntime.iOS-"):
        print(r["identifier"])
' > "$temp/runtimes"
test -s "$temp/runtimes" || { echo "No installed iOS Simulator runtime" >&2; exit 1; }
for model in iPhone-11 iPhone-12-Pro; do
  udid=""
  while IFS= read -r runtime; do
    if candidate="$(xcrun simctl create "MySonTextQA-$model-$$" "com.apple.CoreSimulator.SimDeviceType.$model" "$runtime")"; then
      if [[ "$candidate" =~ ^[0-9A-Fa-f]{8}-([0-9A-Fa-f]{4}-){3}[0-9A-Fa-f]{12}$ ]]; then
        udid="$candidate"
        created+=("$udid")
        break
      fi
      echo "simctl returned an unexpected identifier" >&2
      exit 1
    fi
  done < "$temp/runtimes"
  test -n "$udid" || { echo "No installed runtime supports $model" >&2; exit 1; }
  xcrun simctl boot "$udid"
  xcrun simctl bootstatus "$udid" -b
  test_status=0
  xcodebuild test -project "$project" -scheme Iney -configuration Debug \
    -destination "platform=iOS Simulator,id=$udid" \
    -derivedDataPath "$temp/Derived" -resultBundlePath "$results/$model.xcresult" \
    -parallel-testing-enabled NO -only-testing:IneyUITests/JournalSmoke || test_status=$?
  mkdir -p "$results/$model-attachments"
  xcrun xcresulttool export attachments --path "$results/$model.xcresult" \
    --output-path "$results/$model-attachments"
  xcrun simctl shutdown "$udid"
  test "$test_status" -eq 0 || exit "$test_status"
done
