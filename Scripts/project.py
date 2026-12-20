"""Recreate the checked-in Xcode project with the Python standard library."""
import hashlib, json, plistlib
from pathlib import Path
from xml.sax.saxutils import escape

ROOT=Path(__file__).resolve().parent.parent
def uid(s): return hashlib.sha256(s.encode()).hexdigest()[:24].upper()
def arr(values): return "(" + "".join(str(v)+"," for v in values) + ")"
def q(s): return json.dumps(str(s))
objects={}
def obj(key,cls,attrs):
    ref=uid(key); objects[ref]=(cls,attrs); return ref
def pfile(k,t,path,tree="SOURCE_ROOT"):
    return obj(k,"PBXFileReference",{"lastKnownFileType":q(t),"path":q(path),"sourceTree":q(tree)})
sources=sorted((ROOT/"Sources").glob("*.swift"))
sf=[pfile("file:"+p.name,"sourcecode.swift","Sources/"+p.name) for p in sources]
resources=[pfile("fonts","folder","Resources/Fonts"),pfile("art","folder.assetcatalog","Resources/Assets.xcassets"),pfile("privacy","text.xml","Resources/PrivacyInfo.xcprivacy")]
info=pfile("plist","text.plist.xml","Resources/Info.plist")
prod=obj("product","PBXFileReference",{"explicitFileType":"wrapper.application","includeInIndex":"0","path":"Iney.app","sourceTree":"BUILT_PRODUCTS_DIR"})
def group(k,files,name=None): return obj(k,"PBXGroup",{**({"name":q(name)} if name else {}),"children":arr(files),"sourceTree":q("<group>")})
tests=sorted((ROOT/"UITests").glob("*.swift"))
testrefs=[pfile("ui:"+p.name,"sourcecode.swift","UITests/"+p.name) for p in tests]
testprod=obj("testproduct","PBXFileReference",{"explicitFileType":"wrapper.cfbundle","includeInIndex":"0","path":"IneyUITests.xctest","sourceTree":"BUILT_PRODUCTS_DIR"})
main=group("main",[group("sourcegroup",sf,"Sources"),group("resgroup",resources+[info],"Resources"),group("uigroup",testrefs,"UITests"),group("products",[prod,testprod],"Products")])
def phase(k,c,refs):
    builds=[obj("build:"+r,"PBXBuildFile",{"fileRef":r}) for r in refs]
    return obj(k,c,{"buildActionMask":"2147483647","files":arr(builds),"runOnlyForDeploymentPostprocessing":"0"})
phases=[phase("sources","PBXSourcesBuildPhase",sf),phase("frameworks","PBXFrameworksBuildPhase",[]),phase("resources","PBXResourcesBuildPhase",resources)]
def cnfs(scope,base):
    refs=[]
    for typ in ("Debug","Release"):
        settings=dict(base)
        if scope=="project":
            settings.update({"SDKROOT":"iphoneos","SWIFT_VERSION":"5.0","SWIFT_OPTIMIZATION_LEVEL":q("-Onone" if typ=="Debug" else "-O"),"DEBUG_INFORMATION_FORMAT":q("dwarf" if typ=="Debug" else "dwarf-with-dsym"),"ENABLE_TESTABILITY":"YES" if typ=="Debug" else "NO"})
            if typ=="Debug": settings["SWIFT_ACTIVE_COMPILATION_CONDITIONS"]=q("DEBUG $(inherited)")
        refs.append(obj(scope+typ,"XCBuildConfiguration",{"buildSettings":"{ "+" ".join(k+" = "+v+";" for k,v in sorted(settings.items()))+" }","name":typ}))
    return obj(scope+"configs","XCConfigurationList",{"buildConfigurations":arr(refs),"defaultConfigurationIsVisible":"0","defaultConfigurationName":"Release"})
pc=cnfs("project",{"IPHONEOS_DEPLOYMENT_TARGET":"15.0","CLANG_ENABLE_MODULES":"YES","CLANG_ENABLE_OBJC_ARC":"YES"})
tc=cnfs("target",{"ASSETCATALOG_COMPILER_APPICON_NAME":"AppIcon","CODE_SIGN_STYLE":"Automatic","CURRENT_PROJECT_VERSION":"3","ENABLE_PREVIEWS":"NO","GENERATE_INFOPLIST_FILE":"NO","INFOPLIST_FILE":q("Resources/Info.plist"),"LD_RUNPATH_SEARCH_PATHS":q("$(inherited) @executable_path/Frameworks"),"MARKETING_VERSION":q("1.1"),"PRODUCT_BUNDLE_IDENTIFIER":q("app.iney.lyricsnotebook"),"PRODUCT_NAME":"Iney","SUPPORTED_PLATFORMS":q("iphoneos iphonesimulator"),"SUPPORTS_MACCATALYST":"NO","TARGETED_DEVICE_FAMILY":q("1")})
target=obj("target","PBXNativeTarget",{"buildConfigurationList":tc,"buildPhases":arr(phases),"buildRules":"()","dependencies":"()","name":"Iney","productName":"Iney","productReference":prod,"productType":q("com.apple.product-type.application")})
testphases=[phase("uisources","PBXSourcesBuildPhase",testrefs),phase("uiframeworks","PBXFrameworksBuildPhase",[]),phase("uiresources","PBXResourcesBuildPhase",[])]
testconfig=cnfs("uitest",{"CODE_SIGN_STYLE":"Automatic","GENERATE_INFOPLIST_FILE":"YES","LD_RUNPATH_SEARCH_PATHS":q("$(inherited) @executable_path/Frameworks @loader_path/Frameworks"),"PRODUCT_BUNDLE_IDENTIFIER":q("app.iney.lyricsnotebook.uitests"),"PRODUCT_NAME":"IneyUITests","SUPPORTED_PLATFORMS":q("iphonesimulator"),"TARGETED_DEVICE_FAMILY":q("1"),"TEST_TARGET_NAME":"Iney"})
proxy=obj("uiproxy","PBXContainerItemProxy",{"containerPortal":uid("project"),"proxyType":"1","remoteGlobalIDString":target,"remoteInfo":"Iney"})
dependency=obj("uidependency","PBXTargetDependency",{"target":target,"targetProxy":proxy})
uitarget=obj("uitarget","PBXNativeTarget",{"buildConfigurationList":testconfig,"buildPhases":arr(testphases),"buildRules":"()","dependencies":arr([dependency]),"name":"IneyUITests","productName":"IneyUITests","productReference":testprod,"productType":q("com.apple.product-type.bundle.ui-testing")})
project=obj("project","PBXProject",{"attributes":"{ BuildIndependentTargetsInParallel = YES; LastUpgradeCheck = 1640; TargetAttributes = { "+uitarget+" = { TestTargetID = "+target+"; }; }; }","buildConfigurationList":pc,"compatibilityVersion":q("Xcode 14.0"),"developmentRegion":"ru","hasScannedForEncodings":"0","knownRegions":arr(["ru","Base"]),"mainGroup":main,"productRefGroup":uid("products"),"projectDirPath":q(""),"projectRoot":q(""),"targets":arr([target,uitarget])})
proj=ROOT/"Iney.xcodeproj"; proj.mkdir(exist_ok=True)
data="// !$*UTF8*$!\n{\n archiveVersion = 1;\n classes = {};\n objectVersion = 56;\n objects = {\n"
for ref,(cls,attrs) in sorted(objects.items()): data+=" "+ref+" = { isa = "+cls+"; "+" ".join(k+" = "+v+";" for k,v in attrs.items())+" };\n"
data+=" };\n rootObject = "+project+";\n}\n"
(proj/"project.pbxproj").write_text(data,encoding="utf-8")
sd=proj/"xcshareddata/xcschemes";sd.mkdir(parents=True,exist_ok=True)
b='<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="'+target+'" BuildableName="Iney.app" BlueprintName="Iney" ReferencedContainer="container:Iney.xcodeproj"/>'
ui='<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="'+uitarget+'" BuildableName="IneyUITests.xctest" BlueprintName="IneyUITests" ReferencedContainer="container:Iney.xcodeproj"/>'
scheme='<?xml version="1.0" encoding="UTF-8"?><Scheme LastUpgradeVersion="1640" version="1.7"><BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries><BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">'+b+'</BuildActionEntry><BuildActionEntry buildForTesting="YES" buildForRunning="NO" buildForProfiling="NO" buildForArchiving="NO" buildForAnalyzing="NO">'+ui+'</BuildActionEntry></BuildActionEntries></BuildAction><TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB"><Testables><TestableReference skipped="NO" parallelizable="NO">'+ui+'</TestableReference></Testables></TestAction><LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" allowLocationSimulation="YES"><BuildableProductRunnable runnableDebuggingMode="0">'+b+'</BuildableProductRunnable></LaunchAction><ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" savedToolIdentifier="" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES"><BuildableProductRunnable runnableDebuggingMode="0">'+b+'</BuildableProductRunnable></ProfileAction><AnalyzeAction buildConfiguration="Debug"/><ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/></Scheme>'
(sd/"Iney.xcscheme").write_text(scheme,encoding="utf-8")
info={"CFBundleDevelopmentRegion":"ru","CFBundleDisplayName":"My SonText","CFBundleExecutable":"$(EXECUTABLE_NAME)","CFBundleIdentifier":"$(PRODUCT_BUNDLE_IDENTIFIER)","CFBundleInfoDictionaryVersion":"6.0","CFBundleName":"My SonText","CFBundlePackageType":"APPL","CFBundleShortVersionString":"$(MARKETING_VERSION)","CFBundleVersion":"$(CURRENT_PROJECT_VERSION)","LSRequiresIPhoneOS":True,"UILaunchScreen":{"UIColorName":"LaunchColor"},"UIRequiredDeviceCapabilities":["arm64"],"UISupportedInterfaceOrientations":["UIInterfaceOrientationPortrait"],"UIUserInterfaceStyle":"Dark","UIAppFonts":["Fonts/"+p.name for p in sorted((ROOT/"Resources/Fonts").glob("*.ttf"))],"UIApplicationSceneManifest":{"UIApplicationSupportsMultipleScenes":False,"UISceneConfigurations":{"UIWindowSceneSessionRoleApplication":[{"UISceneConfigurationName":"Основное окно","UISceneDelegateClassName":"$(PRODUCT_MODULE_NAME).SceneDelegate"}]}}}
(ROOT/"Resources/Info.plist").write_bytes(plistlib.dumps(info))
print("PROJECT OK:",len(sources),"Swift files;",len(info["UIAppFonts"]),"bundled fonts")