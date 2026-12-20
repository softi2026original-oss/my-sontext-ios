"""Verify the device product, independent of the original build machine."""
from pathlib import Path
import hashlib, json, plistlib, struct, sys, zipfile

file=Path(sys.argv[1])
digest=hashlib.sha256(file.read_bytes()).hexdigest()
if len(sys.argv)>2:
    assert Path(sys.argv[2]).read_text(encoding='utf-8').split()[0]==digest,'Checksum mismatch'
with zipfile.ZipFile(file) as z:
    assert z.testzip() is None, 'Corrupted IPA'
    root='Payload/Iney.app/'
    i=plistlib.loads(z.read(root+'Info.plist'))
    assert i['CFBundleDisplayName']=='My SonText'
    assert i['CFBundleIdentifier']=='app.iney.lyricsnotebook', 'Bundle identifier changed'
    assert str(i['CFBundleVersion'])=='3' and str(i['CFBundleShortVersionString'])=='1.1'
    assert i['UIDeviceFamily']==[1] and i['CFBundleSupportedPlatforms']==['iPhoneOS']
    assert i['MinimumOSVersion']=='15.0'
    assert i.get('CFBundleIcons',{}).get('CFBundlePrimaryIcon') and root+'Assets.car' in z.namelist()
    assert root+'embedded.mobileprovision' not in z.namelist(), 'Unexpected distribution profile'
    exe=z.read(root+i['CFBundleExecutable'])
    magic,cpu,sub,kind,num,length,flags,res=struct.unpack_from('<8I',exe)
    assert magic==0xfeedfacf and cpu==0x0100000c and kind==2 and len(exe)>16384
    j=32; platforms=[]
    for _ in range(num):
        cmd,size=struct.unpack_from('<2I',exe,j)
        assert size>=8 and j+size<=32+length
        if cmd==0x32: platforms.append(struct.unpack_from('<2I',exe,j+8))
        j+=size
    if platforms: assert all(platform==2 and version==0x000f0000 for platform,version in platforms)
    privacy=plistlib.loads(z.read(root+'PrivacyInfo.xcprivacy'))
    assert not privacy['NSPrivacyTracking'] and not privacy['NSPrivacyCollectedDataTypes']
    credits=json.loads(z.read(root+'Fonts/Credits.json'))
    assert len(credits)==15 and sorted(i['UIAppFonts'])==sorted('Fonts/'+f['file'] for f in credits)
    for f in credits:
        assert hashlib.sha256(z.read(root+'Fonts/'+f['file'])).hexdigest()==f['sha256']
        assert b'SIL OPEN FONT LICENSE' in z.read(root+'Fonts/'+f['license']).upper()
print(json.dumps({'name':i['CFBundleDisplayName'],'version':str(i['CFBundleShortVersionString']),
                  'build':str(i['CFBundleVersion']),'architecture':'arm64','platform':'iPhoneOS',
                  'minimum_ios':i['MinimumOSVersion'],'bundle_id':i['CFBundleIdentifier'],
                  'size_bytes':file.stat().st_size,'sha256':digest,'distribution_profile':False,'fonts':15}))
