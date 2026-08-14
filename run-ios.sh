#!/usr/bin/env bash
#
# run-ios.sh — export, build, and launch Captain Cooks on the iOS Simulator.
#
# macOS + Apple Silicon only. One command: Godot export -> inject the native
# WebView plugin -> xcodebuild -> boot -> install -> launch.
#
# The stock Godot iOS export template ships an Intel-only (x86_64) simulator
# engine, which will not run on an Apple Silicon simulator. If this install's
# template is the stock one, step 3 fails loudly with instructions.
#
# Usage:
#   ./run-ios.sh                     # export, build, run on the default device
#   SIM_DEVICE="iPhone 17 Pro" ./run-ios.sh
#   ./run-ios.sh --shot out.png      # also save a screenshot after launch
#   GODOT=/path/to/Godot ./run-ios.sh
#
set -euo pipefail

GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
DEVICE="${SIM_DEVICE:-iPhone 17}"
BUNDLE_ID="com.captaincooksthegame.game"
SCHEME="captain-cooks"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="$PROJECT_DIR/build/ios"
# Keep DerivedData OUTSIDE build/ios: the exported project sets
# FRAMEWORK_SEARCH_PATHS = $(PROJECT_DIR)/** (= build/ios/**), so simulator
# DerivedData sitting inside it can leak simulator artifacts into a later
# device build. A sibling directory stays out of that search path.
DERIVED_DIR="$PROJECT_DIR/build/sim-deriveddata"

SHOT=""
[ "${1:-}" = "--shot" ] && SHOT="${2:?--shot needs an output path}"

fail() { echo "ERROR: $*" >&2; exit 1; }

[ "$(uname)" = "Darwin" ] || fail "macOS only (this drives the iOS Simulator). Use ./run-android.sh here."
[ -x "$GODOT" ] || fail "Godot not found at '$GODOT' (set GODOT=/path/to/Godot)."
command -v xcodebuild >/dev/null || fail "Xcode not installed."

# --- 1. export ----------------------------------------------------------------
echo "==> [1/6] Exporting the iOS project from Godot..."
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"
"$GODOT" --headless --path "$PROJECT_DIR" --export-debug "iOS" "$BUILD_DIR/captain-cooks.ipa" 2>&1 \
  | grep -E "DONE|FAILED|ERROR: (Project|Cannot)" || true
XCODEPROJ=$(find "$BUILD_DIR" -maxdepth 1 -name "*.xcodeproj" | head -1)
[ -n "$XCODEPROJ" ] || fail "Godot export failed (no .xcodeproj produced)."

# --- 2. inject the native iOS WebView plugin ----------------------------------
# Godot regenerates build/ios/ on every export, so the native plugin has to be
# re-applied each time: the in-app WKWebView that the 18+ age gate's Terms and
# Privacy links open in. See native_ios/ and autoload/porthole.gd.
echo "==> [2/6] Injecting the iOS native WebView plugin..."
python3 "$PROJECT_DIR/native_ios/inject_ios_natives.py" "$PROJECT_DIR/native_ios" "$BUILD_DIR"

# --- 3. sanity: is the simulator engine arm64? --------------------------------
echo "==> [3/6] Checking the simulator engine has an arm64 slice..."
SIM_LIB=$(find "$BUILD_DIR" -path "*ios-arm64_x86_64-simulator/libgodot.a" | head -1)
if [ -z "$SIM_LIB" ] || ! lipo -info "$SIM_LIB" 2>/dev/null | grep -q "arm64"; then
  fail "The exported simulator engine is missing or Intel-only — this Godot
       install's iOS export template needs an arm64 simulator slice patched in
       before it will run on Apple Silicon."
fi

# --- 4. build -----------------------------------------------------------------
echo "==> [4/6] Building for the arm64 simulator..."
xcodebuild -project "$XCODEPROJ" -scheme "$SCHEME" \
  -configuration Debug -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath "$DERIVED_DIR" \
  ARCHS=arm64 ONLY_ACTIVE_ARCH=YES \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
  build >/dev/null
APP=$(find "$DERIVED_DIR/Build/Products" -maxdepth 2 -name "*.app" | head -1)
[ -n "$APP" ] || fail "Build produced no .app."

# --- 5. boot, install, launch -------------------------------------------------
echo "==> [5/6] Booting '$DEVICE' and installing..."
xcrun simctl list devices available | grep -q "$DEVICE (" \
  || fail "No available simulator named '$DEVICE'. See: xcrun simctl list devices"
xcrun simctl boot "$DEVICE" 2>/dev/null || true
open -a Simulator
xcrun simctl install "$DEVICE" "$APP"
xcrun simctl launch --terminate-running-process "$DEVICE" "$BUNDLE_ID"

# --- 6. optional screenshot ---------------------------------------------------
if [ -n "$SHOT" ]; then
  echo "==> [6/6] Saving screenshot to $SHOT..."
  sleep 3
  xcrun simctl io "$DEVICE" screenshot "$SHOT"
else
  echo "==> [6/6] (no --shot; skipping screenshot)"
fi

echo ""
echo "✅ Captain Cooks is running on '$DEVICE'."
