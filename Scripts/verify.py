"""Independent static verification; no third-party packages."""
import hashlib, json, plistlib, re, struct, subprocess, sys
import xml.etree.ElementTree as ET
from pathlib import Path

root=Path(__file__).resolve().parent.parent
fonts=root/'Resources/Fonts'
credits=json.loads((fonts/'Credits.json').read_text(encoding='utf-8'))
assert len(credits)==15
assert len({r['postscript'] for r in credits})==len({r['id'] for r in credits})==15
subprocess.run([sys.executable,str(root/'Scripts/assets.py'),'--verify-only'],check=True)
for font in credits:
    d=(fonts/font['file']).read_bytes()
    assert hashlib.sha256(d).hexdigest()==font['sha256']
    assert 'SIL OPEN FONT LICENSE' in (fonts/font['license']).read_text(encoding='utf-8').upper()
info=plistlib.loads((root/'Resources/Info.plist').read_bytes())
assert sorted(info['UIAppFonts'])==sorted('Fonts/'+e['file'] for e in credits)
assert info['CFBundleDisplayName']=='My SonText' and info['CFBundleName']=='My SonText'
assert info['UISupportedInterfaceOrientations']==['UIInterfaceOrientationPortrait']
assert not info.get('UIBackgroundModes') and not info.get('NSAppTransportSecurity')
assert info['UIApplicationSceneManifest']['UISceneConfigurations']['UIWindowSceneSessionRoleApplication'][0]['UISceneDelegateClassName'].endswith('.SceneDelegate')
scheme=ET.parse(root/'Iney.xcodeproj/xcshareddata/xcschemes/Iney.xcscheme')
pbx=(root/'Iney.xcodeproj/project.pbxproj').read_text(encoding='utf-8')
sources=list((root/'Sources').glob('*.swift'))
assert len(sources)>=13
for file in sources: assert 'Sources/'+file.name in pbx,file
assert 'PRODUCT_BUNDLE_IDENTIFIER = "app.iney.lyricsnotebook"' in pbx
assert 'IPHONEOS_DEPLOYMENT_TARGET = 15.0' in pbx
assert 'MARKETING_VERSION = "1.1"' in pbx and 'CURRENT_PROJECT_VERSION = 3' in pbx
refs=set(re.findall(r'\b[0-9A-F]{24}\b',pbx)); definitions=re.findall(r'^\s*([0-9A-F]{24}) = \{ isa =',pbx,re.M)
assert set(definitions)==refs and len(definitions)==len(set(definitions))
for ref in scheme.findall('.//BuildableReference'): assert ref.attrib['BlueprintIdentifier'] in refs
icons=root/'Resources/Assets.xcassets/AppIcon.appiconset'; meta=json.loads((icons/'Contents.json').read_text(encoding='utf-8'))
assert len(meta['images'])==9
for icon in meta['images']:
    d=(icons/icon['filename']).read_bytes(); assert d[:8]==b'\x89PNG\r\n\x1a\n'
    w,h=struct.unpack_from('>2I',d,16); assert w==h==int(float(icon['size'].split('x')[0])*int(icon['scale'][0])); assert d[25]==2
privacy=plistlib.loads((root/'Resources/PrivacyInfo.xcprivacy').read_bytes())
assert not privacy['NSPrivacyTracking'] and not privacy['NSPrivacyCollectedDataTypes']
assert 'Resources/PrivacyInfo.xcprivacy' in pbx
assert (root/'Resources/Assets.xcassets/LaunchColor.colorset/Contents.json').exists()
print(f'PASS: project graph, {len(sources)} native sources, exact name and upgrade bundle id, iPhone-only Info, 15 fonts/licenses and 9 icons')
