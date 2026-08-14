#!/usr/bin/env python3
"""Convert incoming/ ElevenLabs output into game-ready audio.

SFX: trim to the real content (measured per-file, not a blind fixed cut —
ElevenLabs' generated tail length varies), downmix to mono, resample to
44.1kHz, loudness-match across the set so nothing sits jarringly louder or
quieter than its neighbours, fade out the last ~40-90ms so the trim point
never clicks.

Music: resample to 44.1kHz, kept stereo, encoded to Ogg Vorbis. Loop-worthy
loudness is left alone (no aggressive normalisation on a bed that needs
headroom under SFX and ducking).

Usage: forge_audio.py <incoming_dir> <project_root>
"""
import subprocess
import sys
from pathlib import Path

# name -> (trim_end_seconds, fade_out_seconds)
# trim_end measured via ffmpeg silencedetect per file (see session notes) --
# the point where the last real content ends, plus a small natural-decay
# margin so the cut never feels abrupt.
SFX_PLAN = {
    "tap": (0.18, 0.06),
    "sail": (1.35, 0.10),
    "safe_reveal": (1.00, 0.09),
    "peril_reveal": (1.45, 0.04),
    "collect": (1.45, 0.09),
    "rank_up": (1.90, 0.09),
    "chest_open": (1.30, 0.08),
    "wheel_tick": (0.36, 0.03),
}
MUSIC = ["menu_bed", "voyage_bed"]

LOUDNORM_TARGET_I = "-16"
LOUDNORM_TARGET_TP = "-1.5"
LOUDNORM_TARGET_LRA = "9"


def run(cmd: list[str]) -> None:
    subprocess.run(cmd, check=True, capture_output=True)


def forge_sfx(src: Path, dst: Path, trim_end: float, fade: float) -> None:
    fade_start = max(0.0, trim_end - fade)
    af = (
        f"atrim=0:{trim_end},"
        f"afade=t=out:st={fade_start}:d={fade},"
        f"aformat=channel_layouts=mono,"
        f"aresample=44100,"
        f"loudnorm=I={LOUDNORM_TARGET_I}:TP={LOUDNORM_TARGET_TP}:LRA={LOUDNORM_TARGET_LRA}"
    )
    run([
        "ffmpeg", "-y", "-i", str(src),
        "-af", af,
        "-ar", "44100", "-sample_fmt", "s16",
        str(dst),
    ])


def forge_music(src: Path, dst: Path) -> None:
    af = "aresample=44100,alimiter=limit=0.95"
    run([
        "ffmpeg", "-y", "-i", str(src),
        "-af", af,
        "-ar", "44100", "-ac", "2",
        "-c:a", "libvorbis", "-q:a", "6",
        str(dst),
    ])


def main() -> int:
    incoming = Path(sys.argv[1])
    root = Path(sys.argv[2])
    sfx_out = root / "audio" / "sfx"
    music_out = root / "audio" / "music"
    sfx_out.mkdir(parents=True, exist_ok=True)
    music_out.mkdir(parents=True, exist_ok=True)

    for name, (trim_end, fade) in SFX_PLAN.items():
        src = incoming / f"{name}.wav"
        if not src.exists():
            print(f"forge_audio: missing {src}, skipping")
            continue
        dst = sfx_out / f"{name}.wav"
        forge_sfx(src, dst, trim_end, fade)
        print(f"  sfx/{name}.wav  trimmed to {trim_end}s")

    for name in MUSIC:
        src = incoming / f"{name}.wav"
        if not src.exists():
            print(f"forge_audio: missing {src}, skipping")
            continue
        dst = music_out / f"{name}.ogg"
        forge_music(src, dst)
        print(f"  music/{name}.ogg")

    print("forge_audio: done")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
