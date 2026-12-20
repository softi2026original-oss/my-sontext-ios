"""Independent static verification; no third-party packages."""
import hashlib,json,plistlib,re,struct,xml.etree.ElementTree as ET
from pathlib import Path
r=Path(__file__).resolve().parent.parent; f=r/'Resources/Fonts'
credits=json.loads((f/'Credits.json').read_text(encoding='utf-8')); assert len(credits)==5
code=(r/'Sources/Theme.swift').read_text(encoding='utf-8')
for ent in credits:
    d=(f/ent['file']).read_bytes()
    assert hashlib.sha256(d).hexdigest()==ent['sha256']
    assert 'SIL OPEN FONT LICENSE' in (f/ent['license']).read_text(encoding='utf-8').upper()
    assert ent['postscript'] in code
info=plistlib.loads((r/'Resources/Info.plist').read_bytes()); assert sorted(info['UIAppFonts'])==sorted('Fonts/'+e['file'] for e in credits)
assert info['CFBundleDisplayName']=='My SonText' and info['CFBundleName']=='My SonText'
assert info['UISupportedInterfaceOrientations']==['UIInterfaceOrientationPortrait']
assert not info.get('UIBackgroundModes') and not info.get('NSAppTransportSecurity')
scheme=ET.parse(r/'Iney.xcodeproj/xcshareddata/xcschemes/Iney.xcscheme')
pbx=(r/'Iney.xcodeproj/project.pbxproj').read_text(encoding='utf-8')
sources=list((r/'Sources').glob('*.swift'))
for file in sources: assert 'Sources/'+file.name in pbx
refs=set(re.findall(r'\b[0-9A-F]{24}\b',pbx)); definitions=re.findall(r'^\s*([0-9A-F]{24}) = \{ isa =',pbx,re.M)
assert set(definitions)==refs and len(definitions)==len(set(definitions))
for ref in scheme.findall('.//BuildableReference'): assert ref.attrib['BlueprintIdentifier'] in refs
icons=r/'Resources/Assets.xcassets/AppIcon.appiconset'; meta=json.loads((icons/'Contents.json').read_text(encoding='utf-8'))
assert len(meta['images'])==9
for image in meta['images']:
    d=(icons/image['filename']).read_bytes(); assert d[:8]==b'\x89PNG\r\n\x1a\n'; w,h=struct.unpack_from('>2I',d,16); assert w==h==int(float(image['size'].split('x')[0])*int(image['scale'][0])); assert d[25]==2
assert info['UIApplicationSceneManifest']['UISceneConfigurations']['UIWindowSceneSessionRoleApplication'][0]['UISceneDelegateClassName'].endswith('.SceneDelegate')
privacy=plistlib.loads((r/'Resources/PrivacyInfo.xcprivacy').read_bytes())
assert not privacy['NSPrivacyTracking'] and not privacy['NSPrivacyCollectedDataTypes'] and 'Resources/PrivacyInfo.xcprivacy' in pbx
assert (r/'Resources/Assets.xcassets/LaunchColor.colorset/Contents.json').exists()
print(f'PASS: project graph, {len(sources)} native sources, exact name, iPhone-only Info, 5 font hashes/licenses and 9 icon variants')