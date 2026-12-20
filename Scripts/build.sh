#!/usr/bin/env bash
# Build the arm64 device app; personal distribution signing is done at installation.
set -euo pipefail
cd "$(dirname "$0")/.."
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
out="$PWD/dist"
mkdir -p "$out"
python3 Scripts/verify.py
swiftc -swift-version 5 Sources/Model.swift Tests/ModelChecks.swift -o "$temp/modelcheck"
TZ=Europe/Moscow "$temp/modelcheck"
TZ=America/Los_Angeles "$temp/modelcheck"
xcodebuild -project Iney.xcodeproj -scheme Iney -configuration Release -destination 'generic/platform=iOS' -sdk iphoneos -derivedDataPath "$temp/Derived" CODE_SIGNING_ALLOWED=NO COMPILER_INDEX_STORE_ENABLE=NO build
app="$temp/Derived/Build/Products/Release-iphoneos/Iney.app"
archs="$(xcrun lipo -archs "$app/Iney")"
[[ "$archs" == arm64 ]] || { printf 'Expected a device-only arm64 executable; found %s\n' "$archs" >&2; exit 1; }
plutil -lint "$app/Info.plist"
test -f "$app/Assets.car"
test ! -e "$app/embedded.mobileprovision"
mkdir -p "$temp/pack/Payload"; ditto "$app" "$temp/pack/Payload/Iney.app"
(cd "$temp/pack" && /usr/bin/zip -qryX "$temp/MySonText.ipa" Payload)
python3 Scripts/check_ipa.py "$temp/MySonText.ipa"
cp "$temp/MySonText.ipa" "$out/MySonText.ipa"
(cd "$out" && shasum -a 256 MySonText.ipa | tee MySonText.ipa.sha256)
