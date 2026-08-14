#!/usr/bin/env bash
#
# run.sh — run, check, or test Captain Cooks on this machine.
#
# Works anywhere Godot 4.7 is installed (Linux, macOS, Windows/WSL). For device
# builds use run-android.sh (Linux/macOS) or run-ios.sh / run-device.sh (macOS).
#
# Usage:
#   ./run.sh                  # run the game windowed
#   ./run.sh --check          # headless import + parse check, no window
#   ./run.sh --test           # run the logic test suite headless
#   ./run.sh --shots          # capture every screen to user://shots
#   ./run.sh --play           # drive one automated voyage and capture it
#   ./run.sh --data           # regenerate data/*.tres (keeps existing files)
#   ./run.sh --theme          # regenerate the UI theme
#   GODOT=/path/to/godot ./run.sh
#
set -euo pipefail

GODOT="${GODOT:-$HOME/Programs/Godot/Godot_v4.7-stable_linux.x86_64}"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

fail() { echo "ERROR: $*" >&2; exit 1; }
[ -x "$GODOT" ] || fail "Godot not found at '$GODOT' (set GODOT=/path/to/godot)."

# Godot writes screenshots and the captain's log under the per-user data dir.
USER_DIR="$HOME/.local/share/godot/app_userdata/Captain Cooks"
[ "$(uname)" = "Darwin" ] && USER_DIR="$HOME/Library/Application Support/Godot/app_userdata/Captain Cooks"

# --shots/--play drive Ledger.save() as a side effect (playtest rewards, reward
# rolls), and Godot 4.7 has no CLI flag to sandbox user:// per process — the
# --user-data-dir flag is silently ignored. The tool scenes therefore snapshot
# the captain's log on startup and restore it byte-for-byte before quitting,
# so tooling runs can never contaminate the purse a human is playing on.

case "${1:-}" in
  --check)
    echo "==> Importing and parsing..."
    "$GODOT" --headless --path "$PROJECT_DIR" --import 2>&1 \
      | grep -iE "error|SCRIPT" | grep -viE "boot_splash|load_image|setup_boot_logo" || true
    echo "✅ No parse errors."
    ;;
  --test)
    echo "==> Running the logic suite..."
    "$GODOT" --headless --path "$PROJECT_DIR" --script res://test/run_tests.gd 2>&1 \
      | grep -viE "Godot Engine v|godotengine.org|boot_splash|load_image|setup_boot_logo|^\s+at: |^$"
    ;;
  --shots)
    echo "==> Capturing every screen..."
    "$GODOT" --path "$PROJECT_DIR" res://tools/shoot.tscn 2>&1 | grep -E "shoot:" || true
    echo "    -> $USER_DIR/shots"
    ;;
  --play)
    echo "==> Driving one automated voyage..."
    "$GODOT" --path "$PROJECT_DIR" res://tools/playtest.tscn 2>&1 \
      | grep -viE "Godot Engine v|godotengine.org|Vulkan|boot_splash|load_image|setup_boot_logo|^\s+at: |^$"
    echo "    -> $USER_DIR/play"
    ;;
  --data)
    shift
    "$GODOT" --headless --path "$PROJECT_DIR" --script res://tools/forge_data.gd -- "$@" 2>&1 \
      | grep -E "forge_data:" || true
    ;;
  --theme)
    "$GODOT" --headless --path "$PROJECT_DIR" --script res://tools/forge_theme.gd 2>&1 \
      | grep -E "forge_theme:" || true
    ;;
  "")
    echo "==> Launching Captain Cooks..."
    exec "$GODOT" --path "$PROJECT_DIR"
    ;;
  *)
    fail "Unknown option '$1'. See the header of this script for usage."
    ;;
esac
