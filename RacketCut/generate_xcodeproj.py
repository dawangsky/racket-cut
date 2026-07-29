#!/usr/bin/env python3
"""Generate a minimal Xcode project for RacketCut."""
from __future__ import annotations

import hashlib
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent
SRC = ROOT / "RacketCut"
OUT = ROOT / "RacketCut.xcodeproj" / "project.pbxproj"


def uid(name: str) -> str:
    return hashlib.md5(name.encode()).hexdigest()[:24].upper()


def main() -> None:
    swift_files = sorted(SRC.rglob("*.swift"))
    assert swift_files, "No Swift files found"

    product_ref = uid("product")
    target_id = uid("target")
    project_id = uid("project")
    main_group = uid("maingroup")
    products_group = uid("products")
    src_group = uid("srcgroup")
    sources_phase = uid("sources")
    resources_phase = uid("resources")
    frameworks_phase = uid("frameworks")
    cfg_list_proj = uid("cfglistproj")
    cfg_list_tgt = uid("cfglisttgt")
    debug_proj = uid("debugproj")
    release_proj = uid("releaseproj")
    debug_tgt = uid("debugtgt")
    release_tgt = uid("releasetgt")
    info_ref = uid("infoplist")
    assets_ref = uid("assets")
    assets_build = uid("assetsbuild")

    file_entries: list[tuple[str, Path, str, str]] = []
    # (key, path, file_ref, build_file)
    for path in swift_files:
        key = str(path.relative_to(SRC))
        file_entries.append((key, path, uid(f"ref:{key}"), uid(f"build:{key}")))

    # Group hierarchy
    children_of: dict[str, list[str]] = defaultdict(list)
    group_id: dict[str, str] = {"": src_group}
    for key, _, _, _ in file_entries:
        parent = str(Path(key).parent)
        if parent == ".":
            parent = ""
        parts = [] if parent == "" else parent.split("/")
        acc: list[str] = []
        prev = ""
        for part in parts:
            acc.append(part)
            cur = "/".join(acc)
            if cur not in group_id:
                group_id[cur] = uid(f"group:{cur}")
                children_of[prev].append(f"G:{cur}")
            prev = cur
        children_of[parent].append(f"F:{key}")

    children_of[""].append("A:assets")
    children_of[""].append("I:info")

    lines: list[str] = []
    w = lines.append
    w("// !$*UTF8*$!")
    w("{")
    w("\tarchiveVersion = 1;")
    w("\tclasses = {};")
    w("\tobjectVersion = 56;")
    w("\tobjects = {")
    w("")

    w("/* Begin PBXBuildFile section */")
    for key, path, fr, bf in file_entries:
        w(f"\t\t{bf} /* {path.name} in Sources */ = {{isa = PBXBuildFile; fileRef = {fr} /* {path.name} */; }};")
    w(f"\t\t{assets_build} /* Assets.xcassets in Resources */ = {{isa = PBXBuildFile; fileRef = {assets_ref} /* Assets.xcassets */; }};")
    w("/* End PBXBuildFile section */")
    w("")

    w("/* Begin PBXFileReference section */")
    w(
        f"\t\t{product_ref} /* RacketCut.app */ = "
        "{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; "
        "path = RacketCut.app; sourceTree = BUILT_PRODUCTS_DIR; };"
    )
    for key, path, fr, bf in file_entries:
        w(
            f"\t\t{fr} /* {path.name} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; "
            f"path = {path.name}; sourceTree = \"<group>\"; }};"
        )
    w(
        f"\t\t{assets_ref} /* Assets.xcassets */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; "
        "path = Assets.xcassets; sourceTree = \"<group>\"; };"
    )
    w(
        f"\t\t{info_ref} /* Info.plist */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; "
        "path = Info.plist; sourceTree = \"<group>\"; };"
    )
    w("/* End PBXFileReference section */")
    w("")

    w("/* Begin PBXFrameworksBuildPhase section */")
    w(f"\t\t{frameworks_phase} /* Frameworks */ = {{")
    w("\t\t\tisa = PBXFrameworksBuildPhase;")
    w("\t\t\tbuildActionMask = 2147483647;")
    w("\t\t\tfiles = (")
    w("\t\t\t);")
    w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    w("\t\t};")
    w("/* End PBXFrameworksBuildPhase section */")
    w("")

    w("/* Begin PBXGroup section */")
    w(f"\t\t{main_group} = {{")
    w("\t\t\tisa = PBXGroup;")
    w("\t\t\tchildren = (")
    w(f"\t\t\t\t{src_group} /* RacketCut */,")
    w(f"\t\t\t\t{products_group} /* Products */,")
    w("\t\t\t);")
    w('\t\t\tsourceTree = "<group>";')
    w("\t\t};")
    w(f"\t\t{products_group} /* Products */ = {{")
    w("\t\t\tisa = PBXGroup;")
    w("\t\t\tchildren = (")
    w(f"\t\t\t\t{product_ref} /* RacketCut.app */,")
    w("\t\t\t);")
    w("\t\t\tname = Products;")
    w('\t\t\tsourceTree = "<group>";')
    w("\t\t};")

    for folder, gid in sorted(group_id.items(), key=lambda x: x[0]):
        name = "RacketCut" if folder == "" else Path(folder).name
        path = "RacketCut" if folder == "" else Path(folder).name
        w(f"\t\t{gid} /* {name} */ = {{")
        w("\t\t\tisa = PBXGroup;")
        w("\t\t\tchildren = (")
        for child in children_of[folder]:
            kind, payload = child.split(":", 1)
            if kind == "G":
                sub = group_id[payload]
                w(f"\t\t\t\t{sub} /* {Path(payload).name} */,")
            elif kind == "F":
                entry = next(e for e in file_entries if e[0] == payload)
                w(f"\t\t\t\t{entry[2]} /* {entry[1].name} */,")
            elif kind == "A":
                w(f"\t\t\t\t{assets_ref} /* Assets.xcassets */,")
            elif kind == "I":
                w(f"\t\t\t\t{info_ref} /* Info.plist */,")
        w("\t\t\t);")
        w(f"\t\t\tpath = {path};")
        w('\t\t\tsourceTree = "<group>";')
        w("\t\t};")
    w("/* End PBXGroup section */")
    w("")

    w("/* Begin PBXNativeTarget section */")
    w(f"\t\t{target_id} /* RacketCut */ = {{")
    w("\t\t\tisa = PBXNativeTarget;")
    w(f"\t\t\tbuildConfigurationList = {cfg_list_tgt} /* Build configuration list for PBXNativeTarget \"RacketCut\" */;")
    w("\t\t\tbuildPhases = (")
    w(f"\t\t\t\t{sources_phase} /* Sources */,")
    w(f"\t\t\t\t{frameworks_phase} /* Frameworks */,")
    w(f"\t\t\t\t{resources_phase} /* Resources */,")
    w("\t\t\t);")
    w("\t\t\tbuildRules = (")
    w("\t\t\t);")
    w("\t\t\tdependencies = (")
    w("\t\t\t);")
    w("\t\t\tname = RacketCut;")
    w("\t\t\tproductName = RacketCut;")
    w(f"\t\t\tproductReference = {product_ref} /* RacketCut.app */;")
    w('\t\t\tproductType = "com.apple.product-type.application";')
    w("\t\t};")
    w("/* End PBXNativeTarget section */")
    w("")

    w("/* Begin PBXProject section */")
    w(f"\t\t{project_id} /* Project object */ = {{")
    w("\t\t\tisa = PBXProject;")
    w("\t\t\tattributes = {")
    w("\t\t\t\tBuildIndependentTargetsInParallel = 1;")
    w('\t\t\t\tLastSwiftUpdateCheck = 1600;')
    w("\t\t\t\tLastUpgradeCheck = 1600;")
    w("\t\t\t\tTargetAttributes = {")
    w(f"\t\t\t\t\t{target_id} = {{")
    w("\t\t\t\t\t\tCreatedOnToolsVersion = 16.0;")
    w("\t\t\t\t\t};")
    w("\t\t\t\t};")
    w("\t\t\t};")
    w(f"\t\t\tbuildConfigurationList = {cfg_list_proj} /* Build configuration list for PBXProject \"RacketCut\" */;")
    w('\t\t\tcompatibilityVersion = "Xcode 14.0";')
    w("\t\t\tdevelopmentRegion = \"zh-Hans\";")
    w("\t\t\thasScannedForEncodings = 0;")
    w("\t\t\tknownRegions = (")
    w("\t\t\t\ten,")
    w("\t\t\t\tBase,")
    w('\t\t\t\t"zh-Hans",')
    w("\t\t\t);")
    w(f"\t\t\tmainGroup = {main_group};")
    w(f"\t\t\tproductRefGroup = {products_group} /* Products */;")
    w('\t\t\tprojectDirPath = "";')
    w('\t\t\tprojectRoot = "";')
    w("\t\t\ttargets = (")
    w(f"\t\t\t\t{target_id} /* RacketCut */,")
    w("\t\t\t);")
    w("\t\t};")
    w("/* End PBXProject section */")
    w("")

    w("/* Begin PBXResourcesBuildPhase section */")
    w(f"\t\t{resources_phase} /* Resources */ = {{")
    w("\t\t\tisa = PBXResourcesBuildPhase;")
    w("\t\t\tbuildActionMask = 2147483647;")
    w("\t\t\tfiles = (")
    w(f"\t\t\t\t{assets_build} /* Assets.xcassets in Resources */,")
    w("\t\t\t);")
    w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    w("\t\t};")
    w("/* End PBXResourcesBuildPhase section */")
    w("")

    w("/* Begin PBXSourcesBuildPhase section */")
    w(f"\t\t{sources_phase} /* Sources */ = {{")
    w("\t\t\tisa = PBXSourcesBuildPhase;")
    w("\t\t\tbuildActionMask = 2147483647;")
    w("\t\t\tfiles = (")
    for key, path, fr, bf in file_entries:
        w(f"\t\t\t\t{bf} /* {path.name} in Sources */,")
    w("\t\t\t);")
    w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    w("\t\t};")
    w("/* End PBXSourcesBuildPhase section */")
    w("")

    def build_settings_project(is_debug: bool) -> list[str]:
        s = [
            "\t\t\tisa = XCBuildConfiguration;",
            "\t\t\tbuildSettings = {",
            '\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;',
            '\t\t\t\tCLANG_ENABLE_MODULES = YES;',
            '\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;',
            '\t\t\t\tCOPY_PHASE_STRIP = NO;',
            f'\t\t\t\tDEBUG_INFORMATION_FORMAT = "{"dwarf" if is_debug else "dwarf-with-dsym"}";',
            '\t\t\t\tGCC_DYNAMIC_NO_PIC = NO;' if is_debug else '\t\t\t\tGCC_DYNAMIC_NO_PIC = YES;',
            '\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;',
            '\t\t\t\tONLY_ACTIVE_ARCH = YES;' if is_debug else '\t\t\t\tONLY_ACTIVE_ARCH = NO;',
            '\t\t\t\tSDKROOT = iphoneos;',
            '\t\t\t\tSWIFT_VERSION = 5.0;',
        ]
        if is_debug:
            s.insert(-1, '\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = "DEBUG $(inherited)";')
            s.insert(-1, '\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-Onone";')
            s.insert(-1, '\t\t\t\tGCC_PREPROCESSOR_DEFINITIONS = ("DEBUG=1", "$(inherited)",);')
        else:
            s.insert(-1, '\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;')
            s.insert(-1, '\t\t\t\tVALIDATE_PRODUCT = YES;')
        s.append("\t\t\t};")
        return s

    def build_settings_target(is_debug: bool) -> list[str]:
        return [
            "\t\t\tisa = XCBuildConfiguration;",
            "\t\t\tbuildSettings = {",
            '\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;',
            '\t\t\t\tCODE_SIGN_STYLE = Automatic;',
            '\t\t\t\tCURRENT_PROJECT_VERSION = 1;',
            '\t\t\t\tDEVELOPMENT_TEAM = "";',
            '\t\t\t\tENABLE_PREVIEWS = YES;',
            '\t\t\t\tGENERATE_INFOPLIST_FILE = NO;',
            '\t\t\t\tINFOPLIST_FILE = RacketCut/Info.plist;',
            '\t\t\t\tLD_RUNPATH_SEARCH_PATHS = ("$(inherited)", "@executable_path/Frameworks",);',
            '\t\t\t\tMARKETING_VERSION = 0.1.0;',
            '\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.racketcut.app;',
            '\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";',
            '\t\t\t\tSUPPORTED_PLATFORMS = "iphoneos iphonesimulator";',
            '\t\t\t\tSUPPORTS_MACCATALYST = NO;',
            '\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;',
            '\t\t\t\tSWIFT_VERSION = 5.0;',
            '\t\t\t\tTARGETED_DEVICE_FAMILY = 1;',
            "\t\t\t};",
        ]

    w("/* Begin XCBuildConfiguration section */")
    w(f"\t\t{debug_proj} /* Debug */ = {{")
    lines.extend(build_settings_project(True))
    w('\t\t\tname = Debug;')
    w("\t\t};")
    w(f"\t\t{release_proj} /* Release */ = {{")
    lines.extend(build_settings_project(False))
    w('\t\t\tname = Release;')
    w("\t\t};")
    w(f"\t\t{debug_tgt} /* Debug */ = {{")
    lines.extend(build_settings_target(True))
    w('\t\t\tname = Debug;')
    w("\t\t};")
    w(f"\t\t{release_tgt} /* Release */ = {{")
    lines.extend(build_settings_target(False))
    w('\t\t\tname = Release;')
    w("\t\t};")
    w("/* End XCBuildConfiguration section */")
    w("")

    w("/* Begin XCConfigurationList section */")
    w(f"\t\t{cfg_list_proj} /* Build configuration list for PBXProject \"RacketCut\" */ = {{")
    w("\t\t\tisa = XCConfigurationList;")
    w("\t\t\tbuildConfigurations = (")
    w(f"\t\t\t\t{debug_proj} /* Debug */,")
    w(f"\t\t\t\t{release_proj} /* Release */,")
    w("\t\t\t);")
    w("\t\t\tdefaultConfigurationIsVisible = 0;")
    w("\t\t\tdefaultConfigurationName = Release;")
    w("\t\t};")
    w(f"\t\t{cfg_list_tgt} /* Build configuration list for PBXNativeTarget \"RacketCut\" */ = {{")
    w("\t\t\tisa = XCConfigurationList;")
    w("\t\t\tbuildConfigurations = (")
    w(f"\t\t\t\t{debug_tgt} /* Debug */,")
    w(f"\t\t\t\t{release_tgt} /* Release */,")
    w("\t\t\t);")
    w("\t\t\tdefaultConfigurationIsVisible = 0;")
    w("\t\t\tdefaultConfigurationName = Release;")
    w("\t\t};")
    w("/* End XCConfigurationList section */")
    w("\t};")
    w(f"\trootObject = {project_id} /* Project object */;")
    w("}")

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"Wrote {OUT} with {len(swift_files)} swift files")


if __name__ == "__main__":
    main()
