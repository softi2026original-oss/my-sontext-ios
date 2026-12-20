#!/usr/bin/env bash
# Build arm64 for iPhoneOS. Personal distribution signing takes place at installation.
set -euo pipefail
cd "$(dirname "$0")/.."
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
out="$PWD/dist"
mkdir -p "$out"
python3 Scripts/verify.py
swiftc Sources/Model.swift Tests/ModelChecks.swift -o "$temp/modelcheck"
"$temp/modelcheck"
xcodebuild -project Iney.xcodeproj -scheme Iney -configuration Release -destination 'generic/platform=iOS' -sdk iphoneos -derivedDataPath "$temp/Derived" CODE_SIGNING_ALLOWED=NO COMPILER_INDEX_STORE_ENABLE=NO build
app="$temp/Derived/Build/Products/Release-iphoneos/Iney.app"
archs="$(xcrun lipo -archs "$app/Iney")"
[[ "$archs" == arm64 ]] || { printf 'Expected a device-only arm64 executable; found %s\n' "$archs" >&2; exit 1; }
plutil -lint "$app/Info.plist"
test -f "$app/Assets.car"
test ! -e "$app/embedded.mobileprovision"
mkdir -p "$temp/pack/Payload"; ditto "$app" "$temp/pack/Payload/Iney.app"
(cd "$temp/pack" && /usr/bin/zip -qryX "$temp/MySonText.ipa" Payload)
python3 - "$temp/MySonText.ipa" <<'PY'
import sys,zipfile,plistlib,json,hashlib
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None
    r='Payload/Iney.app/'
    i=plistlib.loads(z.read(r+'Info.plist'))
    assert i['CFBundleDisplayName']=='My SonText'
    assert i['CFBundleIdentifier']=='app.iney.lyricsnotebook' and i['UIDeviceFamily']==[1] and i['CFBundleSupportedPlatforms']==['iPhoneOS']
    assert len(i['UIAppFonts'])==5 and len(z.read(r+'Iney'))>16384
    privacy=plistlib.loads(z.read(r+'PrivacyInfo.xcprivacy'))
    assert not privacy['NSPrivacyTracking'] and not privacy['NSPrivacyCollectedDataTypes']
    for f in json.loads(z.read(r+'Fonts/Credits.json')):
        assert hashlib.sha256(z.read(r+'Fonts/'+f['file'])).hexdigest()==f['sha256']
        assert len(z.read(r+'Fonts/'+f['license']))>1000
    print('IPA verified: My SonText, iPhoneOS, real arm64 executable, 5 matching fonts/license files, icon, no distribution profile.')
PY
cp "$temp/MySonText.ipa" "$out/MySonText.ipa"
(cd "$out" && shasum -a 256 MySonText.ipa | tee MySonText.ipa.sha256)