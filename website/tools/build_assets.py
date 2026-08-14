#!/usr/bin/env python3
"""Copy and web-optimise Captain Cooks game art into website/assets/.

Reads from the game's art/ tree and never writes to it. Run from anywhere:

    python website/tools/build_assets.py

Everything it produces is deterministic, so it is safe to re-run after the
game art changes.
"""

from __future__ import annotations

import shutil
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "art"
SITE = ROOT / "website"
IMG = SITE / "assets" / "img"
FONTS = SITE / "assets" / "fonts"

# WebP quality. 82 keeps the painted gradients clean without banding.
QUALITY = 82

# source (relative to art/), output stem, target width
SPRITES: list[tuple[str, str, int]] = [
    # brand
    ("brand/logo.png", "logo", 720),
    # captains
    ("chars/captain_default.png", "captain_default", 480),
    ("chars/captain_iron_cook.png", "captain_iron_cook", 480),
    ("chars/captain_golden_cook.png", "captain_golden_cook", 480),
    ("chars/captain_ghost_captain.png", "captain_ghost_captain", 480),
    # ships, side view
    ("ships/ship_starter.png", "ship_starter", 420),
    ("ships/ship_black_pearl.png", "ship_black_pearl", 420),
    ("ships/ship_golden_galleon.png", "ship_golden_galleon", 420),
    ("ships/ship_ghost_ship.png", "ship_ghost_ship", 420),
    ("ships/ship_azure_crest.png", "ship_azure_crest", 420),
    ("ships/ship_red_raider.png", "ship_red_raider", 420),
    # ship from behind, as the gameplay screen shows it
    ("ships/stern_starter.png", "stern_starter", 360),
    # isles
    ("isles/isle_veiled_a.png", "isle_veiled_a", 320),
    ("isles/isle_veiled_b.png", "isle_veiled_b", 320),
    ("isles/isle_veiled_c.png", "isle_veiled_c", 320),
    # the isles and perils shown in the home page strips. The full sets are
    # Isle.SAFE_IDS and Isle.PERIL_IDS; add a line here to surface more.
    ("isles/isle_treasure.png", "isle_treasure", 320),
    ("isles/isle_palm.png", "isle_palm", 320),
    ("isles/isle_golden_chest.png", "isle_golden_chest", 320),
    ("perils/peril_kraken.png", "peril_kraken", 320),
    ("perils/peril_storm.png", "peril_storm", 320),
    ("perils/peril_whirlpool.png", "peril_whirlpool", 320),
    ("perils/peril_pirate_attack.png", "peril_pirate_attack", 320),
    # ui furniture
    ("ui/coin.png", "coin", 128),
    ("ui/chest_closed.png", "chest_closed", 300),
    ("ui/chest_open.png", "chest_open", 300),
    ("ui/wheel_ring.png", "wheel_ring", 480),
    ("ui/wheel_hub.png", "wheel_hub", 240),
    ("ui/wheel_pointer.png", "wheel_pointer", 96),
    ("ui/pu_reveal.png", "pu_reveal", 160),
    ("ui/pu_shield.png", "pu_shield", 160),
    ("ui/pu_skip.png", "pu_skip", 160),
]

# Portrait backdrops used inside the 9:16 phone mockups.
BACKDROPS: list[tuple[str, str]] = [
    ("bg/bg_menu.png", "bg_menu"),
    ("bg/bg_voyage_calm.png", "bg_voyage_calm"),
    ("bg/bg_win.png", "bg_win"),
    ("bg/bg_lose.png", "bg_lose"),
    ("bg/bg_voyage_r2.png", "bg_voyage_r2"),
    ("bg/bg_voyage_r3.png", "bg_voyage_r3"),
]

MOCK_SIZE = (540, 960)

# Landscape crops of the same backdrops, for full-width section banners.
BANNERS: list[tuple[str, str]] = [
    ("bg/bg_menu.png", "banner_menu"),
    ("bg/bg_voyage_r2.png", "banner_voyage"),
    ("bg/bg_lose.png", "banner_peril"),
]

BANNER_SIZE = (1600, 900)

FONT_FILES = [
    "LilitaOne-Regular.ttf",
    "Nunito-Variable.ttf",
    "OFL_LilitaOne.txt",
    "OFL_Nunito.txt",
]


def _open(relative: str) -> Image.Image:
    source = ART / relative
    if not source.exists():
        raise SystemExit(f"missing source art: {source}")
    return Image.open(source).convert("RGBA")


def _save_webp(image: Image.Image, stem: str) -> Path:
    target = IMG / f"{stem}.webp"
    image.save(target, "WEBP", quality=QUALITY, method=6)
    return target


def _resize_to_width(image: Image.Image, width: int) -> Image.Image:
    if image.width <= width:
        return image
    height = round(image.height * width / image.width)
    return image.resize((width, height), Image.LANCZOS)


def _cover(image: Image.Image, size: tuple[int, int]) -> Image.Image:
    target_w, target_h = size
    scale = max(target_w / image.width, target_h / image.height)
    scaled = image.resize(
        (round(image.width * scale), round(image.height * scale)), Image.LANCZOS
    )
    left = (scaled.width - target_w) // 2
    top = (scaled.height - target_h) // 2
    return scaled.crop((left, top, left + target_w, top + target_h))


def build_sprites() -> list[Path]:
    written = []
    for source, stem, width in SPRITES:
        written.append(_save_webp(_resize_to_width(_open(source), width), stem))
    return written


def build_backdrops() -> list[Path]:
    written = []
    for source, stem in BACKDROPS:
        written.append(_save_webp(_cover(_open(source), MOCK_SIZE), stem))
    return written


def build_banners() -> list[Path]:
    written = []
    for source, stem in BANNERS:
        # Banners sit behind text, so they are crushed harder than sprites.
        banner = _cover(_open(source), BANNER_SIZE).convert("RGB")
        target = IMG / f"{stem}.webp"
        banner.save(target, "WEBP", quality=70, method=6)
        written.append(target)
    return written


def build_icons() -> list[Path]:
    icon = _open("icon/app_icon.png")
    written = []

    for size, name in ((192, "icon-192.png"), (512, "icon-512.png"), (180, "apple-touch-icon.png")):
        target = SITE / name
        scaled = icon.resize((size, size), Image.LANCZOS)
        # The icon is painted art, so a 256-colour palette costs nothing visible
        # at these sizes and roughly quarters the file.
        # FASTOCTREE is the only quantiser Pillow allows on RGBA input.
        scaled = scaled.quantize(colors=256, method=Image.FASTOCTREE)
        scaled.save(target, "PNG", optimize=True)
        written.append(target)

    favicon = SITE / "favicon.ico"
    icon.resize((64, 64), Image.LANCZOS).save(
        favicon, "ICO", sizes=[(16, 16), (32, 32), (48, 48), (64, 64)]
    )
    written.append(favicon)

    # Open Graph card: a landscape crop of the menu backdrop with the logo on it.
    # JPEG rather than WebP because some link scrapers still refuse WebP, and
    # rather than PNG because a painted backdrop stores terribly as PNG.
    card = _cover(_open("bg/bg_menu.png"), (1200, 630))
    shade = Image.new("RGBA", card.size, (10, 21, 38, 105))
    card = Image.alpha_composite(card, shade)

    logo = _resize_to_width(_open("brand/logo.png"), 760)
    card.alpha_composite(
        logo, ((card.width - logo.width) // 2, (card.height - logo.height) // 2 - 20)
    )

    og = SITE / "og-image.jpg"
    card.convert("RGB").save(og, "JPEG", quality=86, optimize=True, progressive=True)
    written.append(og)
    return written


def copy_fonts() -> list[Path]:
    written = []
    for name in FONT_FILES:
        source = ART / "fonts" / name
        if not source.exists():
            raise SystemExit(f"missing font: {source}")
        target = FONTS / name
        shutil.copyfile(source, target)
        written.append(target)
    return written


def main() -> None:
    IMG.mkdir(parents=True, exist_ok=True)
    FONTS.mkdir(parents=True, exist_ok=True)

    written: list[Path] = []
    written += build_sprites()
    written += build_backdrops()
    written += build_banners()
    written += build_icons()
    written += copy_fonts()

    total = 0
    oversized = []
    for path in sorted(written):
        size = path.stat().st_size
        total += size
        if size > 200_000 and path.suffix != ".ttf":
            oversized.append((path, size))
        print(f"{size / 1024:8.1f} KB  {path.relative_to(SITE)}")

    print(f"\n{len(written)} files, {total / 1024 / 1024:.2f} MB total")
    if oversized:
        print("\nover the 200 KB budget:")
        for path, size in oversized:
            print(f"  {size / 1024:.1f} KB  {path.relative_to(SITE)}")


if __name__ == "__main__":
    main()
