#!/usr/bin/env python3
"""Inject Captain Cooks' native iOS WebView plugin into a freshly-exported
Godot project.

Godot 4.7 dropped the old static-library iOS plugin system; the only native
hook is godot_apple_embedded_plugins_initialize(). So the plugin is a single
.mm compiled straight into the app that registers an Engine singleton
GDScript drives (see autoload/porthole.gd). Godot regenerates
build/ios/ on every export, so this runs *after* the export (see run-ios.sh)
to:

  1. copy native_ios/captain_web.mm into the generated app source dir,
  2. register it in the Xcode project (project.pbxproj): add it as a compiled
     source, point HEADER_SEARCH_PATHS at the vendored Godot 4.7 headers, compile
     it as C++17 with the engine's ABI defines, and link WebKit,
  3. call captain_web_register() from the engine's iOS plugin hook in dummy.cpp,
  4. bundle PrivacyInfo.xcprivacy (required by every Godot 4.7 iOS export,
     not specific to this plugin — see the file's own header comment),
  5. drop empty *UsageDescription keys from the generated Info.plist (also not
     plugin-specific — Godot writes them regardless; see patch_info_plist()).

Idempotent: re-running on an already-patched project is a no-op. Usage:

    inject_ios_natives.py [--release] <native_ios_dir> <build_ios_dir>

Pass --release when Godot exported with --export-release, so the plugin compiles
without -DDEBUG_ENABLED and matches the release engine template. Omitting it
targets --export-debug, which is what run-ios.sh and run-device.sh use.

where <build_ios_dir> is the export dir containing the generated
<product>.xcodeproj/ and its app source group (i.e. Godot's export_path
parent, e.g. build/ios). The Xcode project name is auto-detected by
globbing <build_ios_dir> for *.xcodeproj, so this does not need to know the
product name in advance.
"""

import glob
import os
import re
import shutil
import sys

MM_FILE = "captain_web.mm"
FRAMEWORKS = ["WebKit"]
REGISTER_FN = "captain_web_register"
UNREGISTER_FN = "captain_web_unregister"

# The app target compiles at gnu++0x with none of the engine's build defines, but
# captain_web.mm #includes engine headers that need C++17 and the exact ABI
# defines the prebuilt libgodot.a was built with. DEBUG_ENABLED in particular
# selects the ClassDB::bind_methodfi overload, so it MUST match the engine
# template Godot exported (template_debug via --export-debug -> on). IOS_SIMULATOR
# is left to TARGET_OS_SIMULATOR in the .mm so one project builds for both sim
# and device. -w: silence warnings dominated by the vendored Godot engine headers
# (core/**), which trip Xcode's default warning flags that Godot itself
# suppresses in its own build.
COMPILER_FLAGS_BASE = ("-std=gnu++17 -w -DIOS_ENABLED -DAPPLE_EMBEDDED_ENABLED "
                       "-DUNIX_ENABLED")


def compiler_flags(is_release):
    """Per-file flags for captain_web.mm, matched to the exported engine template.

    DEBUG_ENABLED must be present for template_debug (--export-debug) and absent
    for template_release (--export-release). A mismatch does not fail the
    compile — it fails the *link*, because the define changes which overloads the
    engine headers declare:

        Undefined symbols for architecture arm64:
          "D_METHODP(char const*, char const* const**, unsigned int)"
          "ClassDB::bind_methodfi(unsigned int, MethodBind*, bool, ...)"

    This cannot be corrected downstream by xcodebuild -configuration Release:
    these flags are attached to the pbxproj build *file* entry, so they apply to
    every configuration, and the engine template was already chosen at export.
    """
    if is_release:
        return COMPILER_FLAGS_BASE
    return COMPILER_FLAGS_BASE + " -DDEBUG_ENABLED"

PRIVACY_MANIFEST = "PrivacyInfo.xcprivacy"
PLUGIN_FILEREF_ID = "F00DBEEF0000000000000EE1"
PLUGIN_BUILDFILE_ID = "F00DBEEF0000000000000EE2"
PRIVACY_FILEREF_ID = "F00DBEEF000000000000AA1"
PRIVACY_BUILDFILE_ID = "F00DBEEF000000000000AA2"


def fail(msg):
    sys.stderr.write("inject_ios_natives: ERROR: %s\n" % msg)
    sys.exit(1)


def patch_pbxproj_plugin(txt, flags):
    if MM_FILE in txt:
        print("inject_ios_natives: pbxproj already has %s, skipping." % MM_FILE)
        return txt

    m = re.search(r"^(\t*)(\S+) /\* dummy\.cpp in Sources \*/ = \{isa = PBXBuildFile;.*$",
                  txt, re.MULTILINE)
    if not m:
        fail("could not find dummy.cpp PBXBuildFile entry in pbxproj")
    indent = m.group(1)
    build_line = ('%s%s /* %s in Sources */ = {isa = PBXBuildFile; fileRef = %s /* %s */; '
                  'settings = {COMPILER_FLAGS = "%s"; }; };'
                  % (indent, PLUGIN_BUILDFILE_ID, MM_FILE, PLUGIN_FILEREF_ID, MM_FILE, flags))
    txt = txt[:m.end()] + "\n" + build_line + txt[m.end():]

    m = re.search(r"^(\t*)(\S+) /\* dummy\.cpp \*/ = \{isa = PBXFileReference;.*$",
                  txt, re.MULTILINE)
    if not m:
        fail("could not find dummy.cpp PBXFileReference entry in pbxproj")
    indent = m.group(1)
    ref_line = ('%s%s /* %s */ = {isa = PBXFileReference; lastKnownFileType = '
                'sourcecode.cpp.objcpp; path = %s; sourceTree = "<group>"; };'
                % (indent, PLUGIN_FILEREF_ID, MM_FILE, MM_FILE))
    txt = txt[:m.end()] + "\n" + ref_line + txt[m.end():]

    m = re.search(r"^(\t*)(\S+) /\* dummy\.cpp \*/,\s*$", txt, re.MULTILINE)
    if not m:
        fail("could not find dummy.cpp group child in pbxproj")
    indent = m.group(1)
    child_line = "%s%s /* %s */," % (indent, PLUGIN_FILEREF_ID, MM_FILE)
    txt = txt[:m.end()] + "\n" + child_line + txt[m.end():]

    m = re.search(r"^(\t*)(\S+) /\* dummy\.cpp in Sources \*/,\s*$", txt, re.MULTILINE)
    if not m:
        fail("could not find dummy.cpp in Sources build phase")
    indent = m.group(1)
    src_line = "%s%s /* %s in Sources */," % (indent, PLUGIN_BUILDFILE_ID, MM_FILE)
    txt = txt[:m.end()] + "\n" + src_line + txt[m.end():]

    print("inject_ios_natives: pbxproj += %s (%s)" % (MM_FILE, ", ".join(FRAMEWORKS)))
    return txt


def patch_header_search_paths(txt, header_dirs):
    if header_dirs and header_dirs[0] in txt:
        print("inject_ios_natives: HEADER_SEARCH_PATHS already set, skipping.")
        return txt
    hs_entries = "".join('\n\t\t\t\t\t"%s",' % d for d in header_dirs)
    hsp_block = ("buildSettings = {"
                 "\n\t\t\t\tHEADER_SEARCH_PATHS = (\n\t\t\t\t\t\"$(inherited)\","
                 + hs_entries + "\n\t\t\t\t);")
    txt, n = re.subn(r"buildSettings = \{", lambda mo: hsp_block, txt)
    if n == 0:
        fail("no buildSettings blocks found in pbxproj")
    return txt


def patch_frameworks(txt, frameworks):
    def add_frameworks(mo):
        inner = mo.group(1)
        additions = "".join(" -framework %s" % fw for fw in frameworks
                            if ("-framework %s" % fw) not in inner)
        if not additions:
            return mo.group(0)
        return 'OTHER_LDFLAGS = "%s%s";' % (inner, additions)

    txt, n = re.subn(r'OTHER_LDFLAGS = "([^"]*)";', add_frameworks, txt)
    if n == 0:
        fail("no OTHER_LDFLAGS found to attach frameworks to")
    return txt


def patch_privacy_manifest(txt):
    if PRIVACY_MANIFEST in txt:
        print("inject_ios_natives: pbxproj already has %s, skipping." % PRIVACY_MANIFEST)
        return txt

    m = re.search(r"^(\t*)(\S+) /\* dummy\.cpp in Sources \*/ = \{isa = PBXBuildFile;.*$",
                  txt, re.MULTILINE)
    if not m:
        fail("could not find dummy.cpp PBXBuildFile entry for the privacy manifest")
    indent = m.group(1)
    build_line = ('%s%s /* %s in Resources */ = {isa = PBXBuildFile; fileRef = %s /* %s */; };'
                  % (indent, PRIVACY_BUILDFILE_ID, PRIVACY_MANIFEST, PRIVACY_FILEREF_ID, PRIVACY_MANIFEST))
    txt = txt[:m.end()] + "\n" + build_line + txt[m.end():]

    m = re.search(r"^(\t*)(\S+) /\* dummy\.cpp \*/ = \{isa = PBXFileReference;.*$",
                  txt, re.MULTILINE)
    if not m:
        fail("could not find dummy.cpp PBXFileReference entry for the privacy manifest")
    indent = m.group(1)
    ref_line = ('%s%s /* %s */ = {isa = PBXFileReference; lastKnownFileType = '
                'text.plist.xml; path = %s; sourceTree = "<group>"; };'
                % (indent, PRIVACY_FILEREF_ID, PRIVACY_MANIFEST, PRIVACY_MANIFEST))
    txt = txt[:m.end()] + "\n" + ref_line + txt[m.end():]

    m = re.search(r"^(\t*)(\S+) /\* dummy\.cpp \*/,\s*$", txt, re.MULTILINE)
    if not m:
        fail("could not find dummy.cpp group child for the privacy manifest")
    indent = m.group(1)
    child_line = "%s%s /* %s */," % (indent, PRIVACY_FILEREF_ID, PRIVACY_MANIFEST)
    txt = txt[:m.end()] + "\n" + child_line + txt[m.end():]

    m = re.search(r"isa = PBXResourcesBuildPhase;.*?files = \(", txt, re.DOTALL)
    if not m:
        fail("could not find a PBXResourcesBuildPhase to bundle the privacy manifest")
    res_line = "\n\t\t\t\t%s /* %s in Resources */," % (PRIVACY_BUILDFILE_ID, PRIVACY_MANIFEST)
    txt = txt[:m.end()] + res_line + txt[m.end():]

    print("inject_ios_natives: pbxproj += %s (bundled resource)" % PRIVACY_MANIFEST)
    return txt


def patch_pbxproj(pbx_path, header_dirs, flags):
    with open(pbx_path, "r", encoding="utf-8") as f:
        txt = f.read()

    txt = patch_pbxproj_plugin(txt, flags)
    txt = patch_privacy_manifest(txt)
    txt = patch_header_search_paths(txt, header_dirs)
    txt = patch_frameworks(txt, FRAMEWORKS)

    with open(pbx_path, "w", encoding="utf-8") as f:
        f.write(txt)
    print("inject_ios_natives: patched %s" % os.path.basename(pbx_path))


def patch_info_plist(app_src_dir):
    """Remove empty *UsageDescription keys from the generated Info.plist.

    Godot writes NSCameraUsageDescription, NSMicrophoneUsageDescription and
    NSPhotoLibraryUsageDescription unconditionally, filling them from
    export_presets.cfg. Captain Cooks touches none of those APIs, so the presets
    leave them blank and the export ships keys with empty values, which Xcode
    reports as:

        warning: The value for NSCameraUsageDescription must be a non-empty
        string.

    An empty usage string is worse than an absent key: it advertises a permission
    the app never requests, and Apple treats a blank description as invalid.
    Clearing them in the presets cannot help — Godot writes the key regardless —
    so the removal belongs here, after the export.

    Only empty values are removed; a populated description is left untouched, so
    this stays correct if a future version does use one of these APIs.
    """
    matches = glob.glob(os.path.join(app_src_dir, "*-Info.plist"))
    if not matches:
        fail("no *-Info.plist found in %s (did the export layout change?)" % app_src_dir)
    plist_path = matches[0]

    with open(plist_path, "r", encoding="utf-8") as f:
        txt = f.read()

    empty_pair = (r"[ \t]*<key>[A-Za-z]*UsageDescription</key>\s*"
                  r"(?:<string>\s*</string>|<string/>)[ \t]*\n")
    found = re.findall(r"<key>([A-Za-z]*UsageDescription)</key>\s*"
                       r"(?:<string>\s*</string>|<string/>)", txt)
    if not found:
        print("inject_ios_natives: no empty usage descriptions in %s"
              % os.path.basename(plist_path))
        return

    with open(plist_path, "w", encoding="utf-8") as f:
        f.write(re.sub(empty_pair, "", txt))
    print("inject_ios_natives: dropped %d empty usage description(s) from %s: %s"
          % (len(found), os.path.basename(plist_path), ", ".join(found)))


def patch_dummy(dummy_path):
    with open(dummy_path, "r", encoding="utf-8") as f:
        txt = f.read()

    init_open = "void godot_apple_embedded_plugins_initialize() {"
    deinit_open = "void godot_apple_embedded_plugins_deinitialize() {"
    if init_open not in txt or deinit_open not in txt:
        fail("could not find the plugin init/deinit hooks in dummy.cpp")

    if REGISTER_FN in txt:
        print("inject_ios_natives: dummy.cpp already has %s, skipping." % REGISTER_FN)
        return

    decls = ('\n// %s (native_ios/%s).\n'
             'extern "C" void %s();\n'
             'extern "C" void %s();\n'
             % (MM_FILE, MM_FILE, REGISTER_FN, UNREGISTER_FN))
    txt = txt.replace(init_open, decls + "\n" + init_open, 1)
    txt = txt.replace(init_open, init_open + "\n\t%s();" % REGISTER_FN, 1)
    txt = txt.replace(deinit_open, deinit_open + "\n\t%s();" % UNREGISTER_FN, 1)
    print("inject_ios_natives: dummy.cpp += %s()" % REGISTER_FN)

    with open(dummy_path, "w", encoding="utf-8") as f:
        f.write(txt)


def find_xcodeproj(build_dir):
    matches = glob.glob(os.path.join(build_dir, "*.xcodeproj"))
    if not matches:
        fail("no *.xcodeproj found in %s" % build_dir)
    if len(matches) > 1:
        fail("more than one *.xcodeproj found in %s: %s" % (build_dir, matches))
    return matches[0]


def main():
    args = [a for a in sys.argv[1:] if a != "--release"]
    is_release = "--release" in sys.argv[1:]
    if len(args) != 2:
        fail("usage: inject_ios_natives.py [--release] <native_ios_dir> <build_ios_dir>")
    native_dir = os.path.abspath(args[0])
    build_dir = os.path.abspath(args[1])

    flags = compiler_flags(is_release)
    print("inject_ios_natives: targeting the %s engine template"
          % ("release" if is_release else "debug"))

    godot_headers = os.path.join(native_dir, "godot")
    if not os.path.isdir(godot_headers):
        fail("missing vendored headers dir %s" % godot_headers)

    xcodeproj = find_xcodeproj(build_dir)
    app_src_dir = xcodeproj[:-len(".xcodeproj")]
    pbx = os.path.join(xcodeproj, "project.pbxproj")
    dummy = os.path.join(app_src_dir, "dummy.cpp")
    for p in (app_src_dir, pbx, dummy):
        if not os.path.exists(p):
            fail("expected export artifact not found: %s" % p)

    mm_src = os.path.join(native_dir, MM_FILE)
    if not os.path.isfile(mm_src):
        fail("missing %s" % mm_src)
    shutil.copy2(mm_src, os.path.join(app_src_dir, MM_FILE))
    print("inject_ios_natives: copied %s -> %s/" % (MM_FILE, app_src_dir))

    manifest_src = os.path.join(native_dir, PRIVACY_MANIFEST)
    if not os.path.isfile(manifest_src):
        fail("missing %s" % manifest_src)
    shutil.copy2(manifest_src, os.path.join(app_src_dir, PRIVACY_MANIFEST))
    print("inject_ios_natives: copied %s -> %s/" % (PRIVACY_MANIFEST, app_src_dir))

    header_dirs = [godot_headers, os.path.join(godot_headers, "platform", "ios")]
    patch_pbxproj(pbx, header_dirs, flags)
    patch_info_plist(app_src_dir)
    patch_dummy(dummy)


if __name__ == "__main__":
    main()
