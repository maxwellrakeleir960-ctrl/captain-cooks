#!/usr/bin/env python3
"""Turn Scenario's black-backdrop renders into game-ready sprites.

Scenario returns each asset centred on a solid black field. Naively keying out
"every dark pixel" punches holes through black sails, dark hulls and storm
clouds, so instead we flood-fill inward from the image border: only the black
that is *connected to the edge* becomes transparent. Interior blacks survive.

Glow bleed (the warm halo around gold, the cyan around the ghost ship) is
preserved as partial alpha by ramping alpha across a luminance band rather than
hard-thresholding, so the halo composites onto the navy game background instead
of leaving a dark rectangle.

Backgrounds skip all of that and are simply cover-cropped to the portrait canvas.

Usage:  cut_art.py <raw_dir> <art_root> [--force]

Entries whose output is already newer than its raw source are left untouched
(pass --force to reprocess everything regardless). This is not just an
optimisation: rewriting a file Godot's editor isn't expecting invites a race
between this script and the editor's own reimport that has, on this project,
repeatedly corrupted the resulting texture cache.
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

# Scenario's backdrop renders at luminance 0-1; the subject's own darks sit far
# above that (the captain's black tricorn medians 37, its 5th percentile 12.8).
# An earlier HI of 62 let the fill escape the backdrop, run up through the hat
# and hollow out the whole character, so the sunset behind him showed through.
# Keep the band tight and just above the backdrop's own noise floor.
LO = 2           # below this luminance the backdrop is fully transparent
HI = 12          # above this we treat the pixel as subject, never backdrop

# Scenario ignores "solid black background" occasionally and renders on white
# instead (chest_open and ship_black_pearl both came back that way). Detect the
# backdrop's polarity per asset from its corners rather than assuming.
LIGHT_LO = 252   # at or above this luminance a light backdrop is transparent
LIGHT_HI = 240   # at or below this we treat the pixel as subject
LIGHT_CORNER = 200.0
ALPHA_FLOOR = 8  # alpha under this counts as empty when finding the bbox
PAD = 0.02       # fraction of the target box left as breathing room

# 9-patch panel sources must reach the texture edge on all four sides --
# transparent padding would put stretchable border pixels inside the frame
# and StyleBoxTexture would smear the gold. These names skip the padded
# fit and are stretch-resized from their trimmed bbox to the exact target.
FLAT_FIT = {
    "panel_ornate",
    "plate_green", "plate_navy", "plate_red", "plate_purple", "plate_tide", "plate_wood",
}

# Ring-shaped assets enclose a backdrop-coloured centre the border flood fill
# can never reach. These get a second fill seeded at the image centre so the
# hole becomes transparent too.
HOLLOW = {"wheel_ring"}

# Isle/peril renders all fit their trimmed bbox to (roughly) the same height,
# but a tall thin composition (a lone plume of smoke) and a squat round one
# (a whirlpool) reach that height with very different amounts of actual opaque
# area, so they end up reading as different sizes on screen even though the
# bounding box fits identically. These multipliers were measured from each
# asset's opaque-pixel area (target: a consistent effective on-screen radius)
# and pull the outliers back toward the middle of the pack.
SIZE_CORRECTIONS = {
    "peril_volcano": 1.15,
    "isle_palm": 1.06,
    "isle_treasure": 1.06,
    "peril_pirate_attack": 1.03,
    "isle_jungle": 1.03,
    "peril_kraken": 1.02,
    "isle_golden_chest": 0.96,
    "isle_calm_bay": 0.95,
    "peril_storm": 0.94,
    "peril_whirlpool": 0.87,
}

# name -> (subfolder, width, height, keep_alpha)
PLAN = {
    "logo":                    ("brand",  900,  540, True),
    "captain_default":         ("chars",  800,  900, True),
    "captain_iron_cook":       ("chars",  800,  900, True),
    "captain_golden_cook":     ("chars",  800,  900, True),
    "captain_ghost_captain":   ("chars",  800,  900, True),
    "ship_starter":            ("ships",  600,  500, True),
    "ship_black_pearl":        ("ships",  600,  500, True),
    "ship_golden_galleon":     ("ships",  600,  500, True),
    "ship_ghost_ship":         ("ships",  600,  500, True),
    "ship_azure_crest":        ("ships",  600,  500, True),
    "ship_red_raider":         ("ships",  600,  500, True),
    "stern_starter":           ("ships",  640,  760, True),
    "stern_black_pearl":       ("ships",  640,  760, True),
    "stern_golden_galleon":    ("ships",  640,  760, True),
    "stern_ghost_ship":        ("ships",  640,  760, True),
    "stern_azure_crest":       ("ships",  640,  760, True),
    "stern_red_raider":        ("ships",  640,  760, True),
    "stern_starter_turn_right": ("ships", 640,  760, True),
    "stern_black_pearl_turn_right": ("ships", 640, 760, True),
    "stern_golden_galleon_turn_right": ("ships", 640, 760, True),
    "stern_ghost_ship_turn_right": ("ships", 640, 760, True),
    "stern_azure_crest_turn_right": ("ships", 640, 760, True),
    "stern_red_raider_turn_right": ("ships", 640, 760, True),
    "isle_palm":               ("isles",  512,  512, True),
    "isle_treasure":           ("isles",  512,  512, True),
    "isle_jungle":             ("isles",  512,  512, True),
    "isle_golden_chest":       ("isles",  512,  512, True),
    "isle_calm_bay":           ("isles",  512,  512, True),
    "isle_covered":            ("isles",  512,  512, True),
    "isle_veiled_a":           ("isles",  512,  512, True),
    "isle_veiled_b":           ("isles",  512,  512, True),
    "isle_veiled_c":           ("isles",  512,  512, True),
    "peril_pirate_attack":     ("perils", 512,  512, True),
    "peril_kraken":            ("perils", 512,  512, True),
    "peril_storm":             ("perils", 512,  512, True),
    "peril_whirlpool":         ("perils", 512,  512, True),
    "peril_skull_island":      ("perils", 512,  512, True),
    "peril_volcano":           ("perils", 512,  512, True),
    "coin":                    ("ui",     256,  256, True),
    "chest_closed":            ("ui",     512,  512, True),
    "chest_open":              ("ui",     512,  512, True),
    "pu_reveal":               ("ui",     256,  256, True),
    "pu_shield":               ("ui",     256,  256, True),
    "pu_skip":                 ("ui",     256,  256, True),
    "panel_ornate":            ("ui",     512,  341, True),
    "plate_green":         ("ui",     216,  144, True),
    "plate_navy":          ("ui",     216,  144, True),
    "plate_red":           ("ui",     216,  144, True),
    "plate_purple":        ("ui",     216,  144, True),
    "plate_tide":          ("ui",     216,  144, True),
    "plate_wood":          ("ui",     216,  144, True),
    "ic_home":                 ("ui",     128,  128, True),
    "ic_settings":             ("ui",     128,  128, True),
    "wheel_pointer":           ("ui",     128,  160, True),
    "wheel_ring":              ("ui",    1024, 1024, True),
    "wheel_hub":               ("ui",     512,  512, True),
    "bg_menu":                 ("bg",    1080, 1920, False),
    "bg_voyage":               ("bg",    1080, 1920, False),
    "bg_voyage_calm":          ("bg",    1080, 1920, False),
    "bg_voyage_wave_b":        ("bg",    1080, 1920, False),
    "bg_voyage_wave_c":        ("bg",    1080, 1920, False),
    "bg_voyage_storm":         ("bg",    1080, 1920, False),
    "bg_voyage_r2":            ("bg",    1080, 1920, False),
    "bg_voyage_r2_calm":       ("bg",    1080, 1920, False),
    "bg_voyage_r2_wave_b":     ("bg",    1080, 1920, False),
    "bg_voyage_r2_wave_c":     ("bg",    1080, 1920, False),
    "bg_voyage_r2_storm":      ("bg",    1080, 1920, False),
    "bg_voyage_r3":            ("bg",    1080, 1920, False),
    "bg_voyage_r3_calm":       ("bg",    1080, 1920, False),
    "bg_voyage_r3_wave_b":     ("bg",    1080, 1920, False),
    "bg_voyage_r3_wave_c":     ("bg",    1080, 1920, False),
    "bg_voyage_r3_storm":      ("bg",    1080, 1920, False),
    "bg_win":                  ("bg",    1080, 1920, False),
    "bg_lose":                 ("bg",    1080, 1920, False),
}


def corner_luma(luma: np.ndarray) -> float:
    h, w = luma.shape
    corners = [luma[2, 2], luma[2, w - 3], luma[h - 3, 2], luma[h - 3, w - 3]]
    return float(np.median(corners))


def hollow_center(img: Image.Image) -> Image.Image:
    """Key out the enclosed backdrop inside a ring asset.

    Scanline flood fill seeded at the centre pixel over the same dark-candidate
    mask cut_alpha uses, so the hole gets the identical soft alpha ramp as the
    outside instead of a hard-edged punch.
    """
    rgba = np.asarray(img.convert("RGBA")).astype(np.float32)
    luma = rgba[..., :3] @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    h, w = luma.shape
    m = corner_luma(luma)
    lo = max(float(LO), m + 2.0)
    hi = max(float(HI), m + 13.0)

    candidate = luma < hi
    filled = np.zeros((h, w), dtype=bool)
    stack = [(w // 2, h // 2)] if candidate[h // 2, w // 2] else []
    while stack:
        x, y = stack.pop()
        if filled[y, x] or not candidate[y, x]:
            continue
        row_candidate = candidate[y]
        row_filled = filled[y]
        left = x
        while left > 0 and row_candidate[left - 1] and not row_filled[left - 1]:
            left -= 1
        right = x
        while right < w - 1 and row_candidate[right + 1] and not row_filled[right + 1]:
            right += 1
        row_filled[left : right + 1] = True
        for neighbour in (y - 1, y + 1):
            if neighbour < 0 or neighbour >= h:
                continue
            near_candidate = candidate[neighbour]
            near_filled = filled[neighbour]
            scan = left
            while scan <= right:
                if near_candidate[scan] and not near_filled[scan]:
                    stack.append((scan, neighbour))
                    while scan <= right and near_candidate[scan]:
                        scan += 1
                else:
                    scan += 1

    ramp = np.clip((luma - lo) / max(hi - lo, 1.0), 0.0, 1.0) * 255.0
    alpha = rgba[..., 3]
    alpha[filled] = np.minimum(alpha[filled], ramp[filled])
    rgba[..., 3] = alpha
    return Image.fromarray(rgba.astype(np.uint8), "RGBA")


def backdrop_mask(luma: np.ndarray, on_light: bool, hi_dark: float) -> np.ndarray:
    """True where the pixel is backdrop reachable from the image border.

    Scanline flood fill, seeded from every dark border pixel. Written by hand
    because Pillow 12's ImageDraw.floodfill silently does nothing on "L" images
    (verified: 523k connected pixels, 0 filled), and neither scipy.ndimage nor
    cv2 is installed. Filling whole runs at a time rather than pixel by pixel
    keeps this fast enough in pure Python for 1024x1024 art.
    """
    h, w = luma.shape
    candidate = luma > LIGHT_HI if on_light else luma < hi_dark
    filled = np.zeros((h, w), dtype=bool)

    stack: list[tuple[int, int]] = []
    for x in range(w):
        if candidate[0, x]:
            stack.append((x, 0))
        if candidate[h - 1, x]:
            stack.append((x, h - 1))
    for y in range(h):
        if candidate[y, 0]:
            stack.append((0, y))
        if candidate[y, w - 1]:
            stack.append((w - 1, y))

    while stack:
        x, y = stack.pop()
        if filled[y, x] or not candidate[y, x]:
            continue

        row_candidate = candidate[y]
        row_filled = filled[y]

        left = x
        while left > 0 and row_candidate[left - 1] and not row_filled[left - 1]:
            left -= 1
        right = x
        while right < w - 1 and row_candidate[right + 1] and not row_filled[right + 1]:
            right += 1
        row_filled[left : right + 1] = True

        for neighbour in (y - 1, y + 1):
            if neighbour < 0 or neighbour >= h:
                continue
            near_candidate = candidate[neighbour]
            near_filled = filled[neighbour]
            scan = left
            while scan <= right:
                if near_candidate[scan] and not near_filled[scan]:
                    stack.append((scan, neighbour))
                    while scan <= right and near_candidate[scan]:
                        scan += 1
                else:
                    scan += 1

    return filled


def denoise_alpha(img: Image.Image, size: int = 9) -> Image.Image:
    """Median-filter the alpha channel to erase salt-and-pepper/checkerboard noise.

    Some Gemini edits return a "transparent" background that is not clean
    binary alpha but a fine speckled dither, most visible punched through fine
    detail like rigging and sail creases. A median filter resolves each pixel
    to its local neighbourhood's typical value, which erases noise at that
    fine a grain while leaving genuine soft edges (which vary smoothly over a
    much larger radius) untouched.
    """
    rgba = np.asarray(img.convert("RGBA")).copy()
    alpha_img = Image.fromarray(rgba[..., 3], "L").filter(ImageFilter.MedianFilter(size))
    rgba[..., 3] = np.asarray(alpha_img)
    return Image.fromarray(rgba, "RGBA")


def cut_alpha(img: Image.Image) -> Image.Image:
    rgba = np.asarray(img.convert("RGBA")).astype(np.float32)

    # User-supplied exports often arrive with a real alpha channel already cut
    # (e.g. Scenario web downloads). Keying those by luma would punch holes in
    # dark rigging, so when a meaningful share of pixels is already transparent
    # the existing alpha is trusted as-is (after a denoise pass — see above).
    if (rgba[..., 3] < 8).mean() > 0.05:
        return denoise_alpha(img.convert("RGBA"))

    luma = rgba[..., :3] @ np.array([0.299, 0.587, 0.114], dtype=np.float32)

    # The backdrop is usually pure black (luma 0-1) but individual renders drift —
    # the volcano came back on ~20-luma charcoal, which a fixed HI=12 band reads as
    # subject, leaving the sprite in a box. Anchor the band to the measured corner
    # luma per asset instead; subjects sit far above their own backdrop in practice.
    m = corner_luma(luma)
    on_light: bool = m > LIGHT_CORNER
    if on_light:
        outside = backdrop_mask(luma, True, 0.0)
        ramp = np.clip((LIGHT_LO - luma) / float(LIGHT_LO - LIGHT_HI), 0.0, 1.0) * 255.0
    else:
        lo = max(float(LO), m + 2.0)
        hi = max(float(HI), m + 13.0)
        outside = backdrop_mask(luma, False, hi)
        ramp = np.clip((luma - lo) / max(hi - lo, 1.0), 0.0, 1.0) * 255.0

    alpha = np.full(luma.shape, 255.0, dtype=np.float32)
    alpha[outside] = ramp[outside]
    rgba[..., 3] = alpha
    return Image.fromarray(rgba.astype(np.uint8), mode="RGBA")


def strip_hull_water(img: Image.Image) -> Image.Image:
    """Remove the baked splash/foam painted at a ship sprite's waterline.

    The static painted water bobs WITH the hull in-game and double-prints
    against the live wake, so it goes: within the bottom band of the sprite,
    pixels that read as water (bright and either desaturated white-foam or
    cool blue) are erased from the alpha, with a feathered edge, and the last
    rows fade out so the hull ends in a soft waterline the engine's own foam
    ring then covers.
    """
    rgba = np.asarray(img.convert("RGBA")).copy()
    alpha = rgba[..., 3].astype(np.float32)

    rows = np.where(alpha.max(axis=1) > 16)[0]
    if rows.size == 0:
        return img
    top, bottom = int(rows[0]), int(rows[-1])
    height = bottom - top
    if height < 40:
        return img
    band_start = top + int(height * 0.66)

    hsv = np.asarray(Image.fromarray(rgba[..., :3], "RGB").convert("HSV")).astype(np.float32)
    hue, sat, val = hsv[..., 0], hsv[..., 1], hsv[..., 2]

    foam = (val > 150.0) & ((sat < 60.0) | ((hue > 118.0) & (hue < 176.0)))
    zone = np.zeros_like(foam)
    zone[band_start:] = True
    water = (foam & zone).astype(np.float32) * 255.0

    blur_radius = max(4, rgba.shape[0] // 400)
    water_img = Image.fromarray(water.astype(np.uint8), "L").filter(
        ImageFilter.GaussianBlur(blur_radius)
    )
    water_mask = np.asarray(water_img).astype(np.float32) / 255.0

    alpha *= 1.0 - water_mask

    rgba[..., 3] = np.clip(alpha, 0, 255).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def solidify_alpha(img: Image.Image) -> Image.Image:
    """Push semi-transparent alpha toward opaque on user ship exports.

    AI matting often leaves pale sails at 40-70% alpha, so the sea shows
    through the canvas in-game. Remap the channel so anything above ~170
    becomes fully opaque while genuine soft edges below stay feathered.
    """
    rgba = np.asarray(img.convert("RGBA")).copy()
    alpha = rgba[..., 3].astype(np.float32)
    remapped = np.clip((alpha - 20.0) / 150.0, 0.0, 1.0) ** 0.85 * 255.0
    rgba[..., 3] = np.clip(remapped, 0, 255).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def waterline_fade(img: Image.Image) -> Image.Image:
    """Fade a ship sprite's lowest rows so the hull seats softly into the sea."""
    rgba = np.asarray(img.convert("RGBA")).copy()
    alpha = rgba[..., 3].astype(np.float32)
    rows = np.where(alpha.max(axis=1) > 16)[0]
    if rows.size == 0:
        return img
    top, bottom = int(rows[0]), int(rows[-1])
    height = bottom - top
    if height < 40:
        return img
    fade_start = top + int(height * 0.90)
    if fade_start >= bottom:
        return img
    span = float(bottom - fade_start)
    for y in range(fade_start, bottom + 1):
        alpha[y] *= max(0.0, 1.0 - (y - fade_start) / span)
    rgba[..., 3] = np.clip(alpha, 0, 255).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def unpremultiply(img: Image.Image) -> Image.Image:
    """Recover true colour in soft edges keyed off a black backdrop.

    Keying a subject shot on black leaves every partially-transparent pixel
    holding `colour * alpha` — the backdrop has been blended in. On hard-edged
    art the affected band is a pixel or two and nobody notices. On something
    with large translucent areas (drifting fog) it reads as a black halo, so
    the backdrop has to be divided back out.
    """
    arr = np.asarray(img).astype(np.float32)
    alpha = arr[..., 3:4] / 255.0
    safe = np.maximum(alpha, 1.0 / 255.0)
    rgb = np.clip(arr[..., :3] / safe, 0.0, 255.0)
    rgb = np.where(alpha > 0.004, rgb, arr[..., :3])
    out = np.concatenate([rgb, arr[..., 3:4]], axis=-1)
    return Image.fromarray(out.astype(np.uint8), "RGBA")


def trim(img: Image.Image) -> Image.Image:
    """Crop to the opaque content, ignoring sparse edge noise.

    A lone stray pixel or a thin low-alpha smear along one edge (leftover
    reflection/shadow artifacts on some older renders) can touch the image
    border and drag the whole bounding box out to it. Requiring a row/column
    to carry a meaningful share of the densest row/column's content — not
    just any pixel above the floor — keeps that noise from being read as
    part of the subject.
    """
    alpha = np.asarray(img)[..., 3]
    row_counts = (alpha > ALPHA_FLOOR).sum(axis=1)
    col_counts = (alpha > ALPHA_FLOOR).sum(axis=0)
    row_min = max(1, int(row_counts.max() * 0.08))
    col_min = max(1, int(col_counts.max() * 0.08))
    rows = np.where(row_counts >= row_min)[0]
    cols = np.where(col_counts >= col_min)[0]
    if rows.size == 0 or cols.size == 0:
        return img
    return img.crop((cols[0], rows[0], cols[-1] + 1, rows[-1] + 1))


def fit_into(
    img: Image.Image,
    box_w: int,
    box_h: int,
    height_priority: bool = False,
    extra_scale: float = 1.0,
) -> Image.Image:
    inner_w = int(box_w * (1.0 - PAD * 2))
    inner_h = int(box_h * (1.0 - PAD * 2))
    if height_priority:
        # Ship icons vary in how much empty margin their source render leaves
        # around the hull, so fitting to whichever axis is tighter (the usual
        # rule) makes some ships read as visibly smaller than others in the
        # same list. Target a consistent height instead — the more stable
        # measure across a "hull + mast" silhouette — and only fall back to
        # width if that would overflow the box.
        scale = inner_h / img.height
        if img.width * scale > inner_w:
            scale = inner_w / img.width
    else:
        scale = min(inner_w / img.width, inner_h / img.height)
    # A manual per-asset correction (SIZE_CORRECTIONS) may ask to grow past
    # the padded inner box, but never past the box itself.
    scale = min(scale * extra_scale, box_w / img.width, box_h / img.height)
    size = (max(1, round(img.width * scale)), max(1, round(img.height * scale)))
    scaled = img.resize(size, Image.LANCZOS)

    canvas = Image.new("RGBA", (box_w, box_h), (0, 0, 0, 0))
    canvas.paste(scaled, ((box_w - size[0]) // 2, (box_h - size[1]) // 2))
    return canvas


def cover_crop(img: Image.Image, box_w: int, box_h: int) -> Image.Image:
    src = img.convert("RGB")
    scale = max(box_w / src.width, box_h / src.height)
    size = (round(src.width * scale), round(src.height * scale))
    scaled = src.resize(size, Image.LANCZOS)
    left = (size[0] - box_w) // 2
    top = (size[1] - box_h) // 2
    return scaled.crop((left, top, left + box_w, top + box_h))


def main() -> int:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    force = "--force" in sys.argv
    raw_dir = Path(args[0])
    art_root = Path(args[1])

    done = 0
    skipped = 0
    missing = []
    for name, (folder, box_w, box_h, keep_alpha) in PLAN.items():
        source = raw_dir / f"{name}.png"
        if not source.exists() or source.stat().st_size < 4096:
            missing.append(name)
            continue

        target = art_root / folder / f"{name}.png"
        if not force and target.exists() and target.stat().st_mtime >= source.stat().st_mtime:
            # Unchanged since it was last cut. Rewriting it anyway (identical
            # bytes) still hands Godot's importer a new mtime to chase, and on
            # this project that has repeatedly raced a concurrently-open
            # editor into a corrupted import cache. Leaving an up-to-date file
            # untouched is free and sidesteps the race entirely.
            skipped += 1
            continue

        img = Image.open(source)
        if keep_alpha:
            source_np = np.asarray(img.convert("RGBA"))
            trusted_alpha = (source_np[..., 3] < 8).mean() > 0.05
            keyed = cut_alpha(img)
            if name.startswith("stern_"):
                # Only luma-keyed Scenario renders carry a baked splash to strip;
                # user exports with real alpha are already water-free, and the
                # foam heuristic would eat their pale sails instead. Those same
                # exports need their matting hardened or the sails stay see-through.
                if trusted_alpha:
                    keyed = solidify_alpha(keyed)
                else:
                    keyed = strip_hull_water(keyed)
                keyed = waterline_fade(keyed)
            if name.startswith("isle_veiled_"):
                keyed = unpremultiply(keyed)
            if name in HOLLOW:
                keyed = hollow_center(keyed)
            if name in FLAT_FIT:
                out = trim(keyed).resize((box_w, box_h), Image.LANCZOS)
            else:
                out = fit_into(
                    trim(keyed),
                    box_w,
                    box_h,
                    height_priority=name.startswith("ship_"),
                    extra_scale=SIZE_CORRECTIONS.get(name, 1.0),
                )
        else:
            out = cover_crop(img, box_w, box_h)

        target.parent.mkdir(parents=True, exist_ok=True)
        out.save(target, optimize=True)
        print(f"  {folder}/{name}.png  {box_w}x{box_h}  {target.stat().st_size // 1024} KB")
        done += 1

    print(f"\ncut_art: {done} written, {skipped} unchanged")
    if missing:
        print(f"cut_art: MISSING {len(missing)} -> {', '.join(sorted(missing))}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
