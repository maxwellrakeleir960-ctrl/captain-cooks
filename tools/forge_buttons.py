#!/usr/bin/env python3
"""Bake the glossy button 9-patch textures that match the approved mockup sheet.

The mockup's buttons are candy-gloss vertical gradients with a dark outer stroke
and rounded corners — StyleBoxFlat cannot gradient, so these are generated as
144x144 PNGs and consumed by forge_theme.gd as StyleBoxTexture 9-patches with a
40px margin. One normal + one pressed state per colour.

Usage:  forge_buttons.py <art_ui_dir>
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SIZE = 144
RADIUS = 40
BORDER = 6
STROKE = (6, 16, 30, 255)
SHADOW_DROP = 7
SHADOW_ALPHA = 110

# name -> (top, mid, bottom, border)
COLOURS = {
    "green":  ((126, 210, 67), (79, 174, 44), (46, 125, 24), (28, 74, 14)),
    "tide":   ((61, 155, 233), (31, 114, 200), (18, 80, 143), (12, 55, 102)),
    "navy":   ((19, 44, 70), (14, 34, 55), (11, 29, 51), (46, 127, 212)),
    "purple": ((142, 79, 197), (110, 53, 165), (78, 35, 120), (53, 24, 91)),
    "wood":   ((122, 74, 33), (90, 51, 21), (58, 32, 8), (42, 23, 6)),
    "red":    ((224, 87, 74), (192, 52, 38), (142, 31, 21), (94, 18, 12)),
}


def rounded_mask(inset: int, radius: int) -> np.ndarray:
    mask = Image.new("L", (SIZE, SIZE), 0)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle(
        (inset, inset, SIZE - 1 - inset, SIZE - 1 - inset), radius=radius, fill=255
    )
    return np.asarray(mask).astype(np.float32) / 255.0


def vertical_gradient(top, mid, bottom, mid_at: float) -> np.ndarray:
    rows = []
    for y in range(SIZE):
        t = y / (SIZE - 1)
        if t < mid_at:
            k = t / mid_at
            colour = [top[i] + (mid[i] - top[i]) * k for i in range(3)]
        else:
            k = (t - mid_at) / (1.0 - mid_at)
            colour = [mid[i] + (bottom[i] - mid[i]) * k for i in range(3)]
        rows.append(colour)
    return np.repeat(np.asarray(rows, dtype=np.float32)[:, None, :], SIZE, axis=1)


def body_box(pressed: bool) -> tuple[int, int]:
    """The button body ends above the canvas bottom to leave room for a soft
    drop shadow; pressed buttons sit lower so the press reads as a push."""
    drop = 3 if pressed else SHADOW_DROP
    return 0, SIZE - 1 - drop


def rounded_mask_box(inset: int, radius: int, bottom: int) -> np.ndarray:
    mask = Image.new("L", (SIZE, SIZE), 0)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle(
        (inset, inset, SIZE - 1 - inset, bottom - inset), radius=radius, fill=255
    )
    return np.asarray(mask).astype(np.float32) / 255.0


def bake(name: str, top, mid, bottom, border, pressed: bool) -> Image.Image:
    canvas = np.zeros((SIZE, SIZE, 4), dtype=np.float32)

    _, body_bottom = body_box(pressed)
    drop = SIZE - 1 - body_bottom
    shadow_img = Image.new("L", (SIZE, SIZE), 0)
    shadow_draw = ImageDraw.Draw(shadow_img)
    shadow_draw.rounded_rectangle(
        (2, drop + 2, SIZE - 3, SIZE - 3), radius=RADIUS, fill=SHADOW_ALPHA
    )
    shadow = np.asarray(
        shadow_img.filter(ImageFilter.GaussianBlur(3))
    ).astype(np.float32)
    canvas[..., 3] = shadow

    body = rounded_mask_box(0, RADIUS, body_bottom)
    border_rgb = np.asarray(border, dtype=np.float32)
    canvas[..., :3] = canvas[..., :3] * (1 - body[..., None]) + border_rgb * body[..., None]
    canvas[..., 3] = np.maximum(canvas[..., 3], body * 255.0)

    if pressed:
        grad = vertical_gradient(mid, bottom, bottom, 0.6)
    else:
        grad = vertical_gradient(top, mid, bottom, 0.55)
    inner = rounded_mask_box(BORDER, RADIUS - BORDER, body_bottom)
    canvas[..., :3] = canvas[..., :3] * (1 - inner[..., None]) + grad * inner[..., None]

    if not pressed:
        gloss_zone = rounded_mask_box(BORDER + 3, RADIUS - BORDER - 3, body_bottom)
        fade = np.clip(1.0 - np.linspace(0, 1, SIZE) / 0.42, 0.0, 1.0) ** 1.6
        gloss = gloss_zone * fade[:, None] * 0.32
        canvas[..., :3] = canvas[..., :3] * (1 - gloss[..., None]) + 255.0 * gloss[..., None]

    img = Image.fromarray(np.clip(canvas, 0, 255).astype(np.uint8), "RGBA")
    draw = ImageDraw.Draw(img)
    draw.rounded_rectangle(
        (0, 0, SIZE - 1, body_bottom), radius=RADIUS, outline=STROKE, width=2
    )
    return img


def bake_toggle(on: bool) -> Image.Image:
    """A premium switch to replace Godot's stock CheckButton art.

    Pill track + round knob, drawn at 2x the on-screen size for clean edges.
    ON: teal-lit navy track, gold-ringed gold knob at the right.
    OFF: near-black track, steel knob at the left.
    """
    w, h = 132, 76
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    track_fill = (28, 74, 96, 255) if on else (13, 20, 32, 255)
    track_edge = (63, 169, 201, 255) if on else (58, 70, 88, 255)
    draw.rounded_rectangle((2, 10, w - 3, h - 11), radius=(h - 21) // 2, fill=track_fill,
                           outline=track_edge, width=4)

    knob_x = w - 38 if on else 38
    if on:
        draw.circle((knob_x, h // 2), 30, fill=(139, 90, 22, 255))
        draw.circle((knob_x, h // 2 - 2), 27, fill=(224, 160, 40, 255))
        draw.circle((knob_x - 8, h // 2 - 11), 9, fill=(255, 233, 160, 235))
    else:
        draw.circle((knob_x, h // 2), 30, fill=(30, 38, 52, 255))
        draw.circle((knob_x, h // 2 - 2), 27, fill=(96, 108, 128, 255))
        draw.circle((knob_x - 8, h // 2 - 11), 9, fill=(180, 190, 205, 160))
    return img


def main() -> int:
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for name, (top, mid, bottom, border) in COLOURS.items():
        for pressed in (False, True):
            suffix = "_pressed" if pressed else ""
            path = out / f"btn_{name}{suffix}.png"
            bake(name, top, mid, bottom, border, pressed).save(path, optimize=True)
            print(f"  {path.name}")
    for on in (True, False):
        path = out / ("toggle_on.png" if on else "toggle_off.png")
        bake_toggle(on).save(path, optimize=True)
        print(f"  {path.name}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
