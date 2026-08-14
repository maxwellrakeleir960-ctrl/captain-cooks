#!/usr/bin/env bash
#
# run-android.sh — export, install, and launch Captain Cooks on Android.
#
# One command: Godot export (gradle) -> adb install -> launch. Works with a
# running emulator OR a plugged-in phone, whichever adb sees first.
#
# Requires: Godot 4.7, a JDK (17 is what Godot's docs specify; 21 is verified
# working on the sibling projects), the Android SDK at ~/Android/Sdk, and the
# Android build template in res://android/ (gitignored and per-machine — this
# script installs it automatically on first run).
#
# minSdk is 24 (Android 7.0) — set in export_presets.cfg, not here.
#
# Usage:
#   ./run-android.sh                 # export, install, launch
#   ./run-android.sh --shot out.png  # also save a screenshot after launch
#   GODOT=/path/to/godot ./run-android.sh
#
set -euo pipefail

GODOT="${GODOT:-$HOME/Programs/Godot/Godot_v4.7-stable_linux.x86_64}"
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="$ANDROID_HOME/platform-tools:$PATH"
ADB="$ANDROID_HOME/platform-tools/adb"
PKG="com.captaincooksthegame.game"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APK="$PROJECT_DIR/build/captain-cooks-debug.apk"

SHOT=""
[ "${1:-}" = "--shot" ] && SHOT="${2:?--shot needs an output path}"

fail() { echo "ERROR: $*" >&2; exit 1; }

[ -x "$GODOT" ] || fail "Godot not found at '$GODOT' (set GODOT=/path/to/godot)."
[ -d "$ANDROID_HOME" ] || fail "Android SDK not found at $ANDROID_HOME."

# --- 1. wire the native in-app WebView helper into the gradle build ----------
# The 18+ age gate's Terms/Privacy links open in a native full-screen Android
# WebView driven through JavaClassWrapper (com.captaincooksthegame.game.WebviewHelper).
# Its source is tracked in native_android/; the gitignored android/ build
# template must carry a copy in its app source set or the class is absent,
# Porthole's _android_helper stays null, and the links silently fall back to the
# system browser. Re-copy every run so a freshly-installed template never loses it.
echo "==> [1/5] Wiring the native Android WebView helper..."
HELPER_SRC="$PROJECT_DIR/native_android/com/captaincooksthegame/game/WebviewHelper.java"
HELPER_DST_DIR="$PROJECT_DIR/android/build/src/main/java/com/captaincooksthegame/game"
[ -f "$HELPER_SRC" ] || fail "missing $HELPER_SRC"
mkdir -p "$HELPER_DST_DIR"
cp "$HELPER_SRC" "$HELPER_DST_DIR/WebviewHelper.java"
echo "    WebviewHelper.java -> android/build/src/main/java/com/captaincooksthegame/game/"

# Godot regenerates res/values/themes.xml on every export and only sets the
# platform splash attribute (API 31+). Below that the androidx backport reads
# the app-namespace attribute of the same name, which Godot never sets, so the
# splash falls back to white and the app appears to start twice. Our copy sets
# both and lives in a qualified folder Godot does not regenerate.
THEME_SRC="$PROJECT_DIR/native_android/res/values-v21/themes.xml"
THEME_DST_DIR="$PROJECT_DIR/android/build/res/values-v21"
[ -f "$THEME_SRC" ] || fail "missing $THEME_SRC"
mkdir -p "$THEME_DST_DIR"
cp "$THEME_SRC" "$THEME_DST_DIR/themes.xml"
echo "    themes.xml -> android/build/res/values-v21/"

# --- 2. export ----------------------------------------------------------------
# --install-android-build-template only does anything alongside a real export
# command; run alone it just boots and idles forever, installing nothing.
echo "==> [2/5] Exporting Android APK from Godot (gradle build)..."
mkdir -p "$PROJECT_DIR/build"
rm -f "$APK"
"$GODOT" --headless --path "$PROJECT_DIR" --install-android-build-template \
  --export-debug "Android" "$APK" 2>&1 \
  | grep -E "DONE|FAILED|ERROR: (Export|Project|Cannot)" || true
[ -f "$APK" ] || fail "Export failed (no APK produced)."
echo "    APK: $(du -h "$APK" | cut -f1)"

# --- 3. ensure a device/emulator ----------------------------------------------
echo "==> [3/5] Checking for a device/emulator..."
"$ADB" start-server >/dev/null 2>&1 || true
if ! "$ADB" get-state 1>/dev/null 2>&1; then
  fail "No device/emulator connected. Plug in a phone with USB debugging on, or start an emulator."
fi
echo -n "    device: "; "$ADB" devices | awk '/\tdevice$/{print $1; exit}'

# --- 4. install ---------------------------------------------------------------
echo "==> [4/5] Installing APK..."
"$ADB" install -r "$APK" 2>&1 | tail -2

# --- 5. launch ----------------------------------------------------------------
echo "==> [5/5] Launching $PKG..."
"$ADB" shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1

if [ -n "$SHOT" ]; then
  echo "==> Saving screenshot to $SHOT..."
  sleep 4
  "$ADB" exec-out screencap -p > "$SHOT"
fi

echo ""
echo "✅ Captain Cooks installed and launched on Android."
