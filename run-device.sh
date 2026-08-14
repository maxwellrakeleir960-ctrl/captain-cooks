#!/usr/bin/env bash
#
# run-device.sh — export Captain Cooks and open it in Xcode for a real iPhone.
#
# macOS only. Godot cannot provision a device build on its own: a free Personal
# Team can only sign through the Xcode GUI. So this script does everything up to
# that point — export, inject the native WebView plugin, open the project — and
# then you pick your device and Team in Xcode and press ▶ Run.
#
# Never hand-edit the generated build/ios/ Xcode project: Godot regenerates it
# on every export and the plugin is re-injected each time.
#
# Usage:
#   ./run-device.sh              # export, inject, open Xcode
#   ./run-device.sh --no-open    # export and inject only
#   GODOT=/path/to/Godot ./run-device.sh
#
set -euo pipefail

GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="$PROJECT_DIR/build/ios"

fail() { echo "ERROR: $*" >&2; exit 1; }

[ "$(uname)" = "Darwin" ] || fail "macOS only (device builds need Xcode). Use ./run-android.sh here."
[ -x "$GODOT" ] || fail "Godot not found at '$GODOT' (set GODOT=/path/to/Godot)."
command -v xcodebuild >/dev/null || fail "Xcode not installed."

echo "==> [1/3] Exporting the iOS project from Godot..."
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"
"$GODOT" --headless --path "$PROJECT_DIR" --export-debug "iOS" "$BUILD_DIR/captain-cooks.ipa" 2>&1 \
  | grep -E "DONE|FAILED|ERROR: (Project|Cannot)" || true
XCODEPROJ=$(find "$BUILD_DIR" -maxdepth 1 -name "*.xcodeproj" | head -1)
[ -n "$XCODEPROJ" ] || fail "Godot export failed (no .xcodeproj produced)."

echo "==> [2/3] Injecting the iOS native WebView plugin..."
python3 "$PROJECT_DIR/native_ios/inject_ios_natives.py" "$PROJECT_DIR/native_ios" "$BUILD_DIR"

if [ "${1:-}" = "--no-open" ]; then
  echo ""
  echo "✅ Exported to $XCODEPROJ (not opened)."
  exit 0
fi

echo "==> [3/3] Opening Xcode..."
open "$XCODEPROJ"

cat <<'NEXT'

✅ Xcode is open. To run on your iPhone:

   1. Select your device in the scheme picker (top bar).
   2. Target ▸ Signing & Capabilities ▸ Team — pick your Apple ID team.
      export_presets.cfg sets team 654K4QVVRL (Coeri Dental, PLLC); on a
      different Apple account change it here, or update that field. It takes
      Apple's 10-character Team ID, never a team name.
   3. Press ▶ Run.
   4. First run only: on the iPhone, Settings ▸ General ▸ VPN & Device
      Management ▸ trust your developer certificate.

NEXT
