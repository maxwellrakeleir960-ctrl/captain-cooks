# STYLE.md — Captain Cooks Art Bible

> **STATUS: DIRECTION LOCKED by two approved reference sheets.**
> `reference/sheet_assets.png` (the asset atlas) and `reference/sheet_screens.png` (the four-screen
> mockup) are the reference. Hexes and prompt wording below stay tunable; **the direction does not
> drift** without an entry in the deviations log.
>
> **No asset is generated before reading this file.** The STYLE PREFIX is pasted **verbatim** into
> every prompt, together with the NEGATIVE PREFIX.

---

## One-line pitch

**Painted premium pirate — hot gold and lantern light on deep navy night sea, ornate carved-wood
frames, and a grin rather than a snarl.**

---

## The emotional thesis — read this first

**This should feel like a treasure hunt at golden hour, not a casino floor at 2am.**

The captain is *delighted* — spyglass up, laughing, mid-adventure. The sea is dramatic but not
threatening. Gold is the reward colour and it is used generously and only where there is value.

> ### Rich, warm and adventurous. The danger is in the decision, not the decoration.

**The rule that keeps it honest: the peril must disappoint, not frighten.** Red, loud for half a
second, then over. No gore, no horror, no dread. A game whose loop is *sink cheaply and go again*
cannot afford a loss screen that punishes — see `GDD.md` Pillar 3.

---

## Reference games

| Game | What we take | What we do **not** take |
|---|---|---|
| **Sea of Thieves** (2D-ified) | Warm painted pirate world, generous gold, comic confidence | Its 3D rendering, its muted realism |
| **Royal Match / Gardenscapes tier** | Chunky rounded buttons, ornate frames, premium mobile finish | Their density — we use far fewer elements per screen |
| **Pirates of the Caribbean key art** | Dramatic sea lighting, silhouetted rigging against sky | Photorealism, grimness, desaturation |
| **The two approved sheets** | **Everything.** They are the reference. | Their "Tiger Coins" footer text and the SHOP button — neither is in v1 |

**Deliberately NOT:**
- **Slot / real-casino aesthetics** — no reels, no chips, no felt, no `$`, no neon "JACKPOT".
- **Horror pirates** — no skeletons-as-threat, no gore, no rotting flesh. Skulls are *decorative
  insignia* on flags and coins, never a scare.
- **Flat vector / corporate illustration** — this art is painted and lit, not flat.
- **Pixel art.** Nothing here is pixel art.

---

## Axes

| Axis | Decision |
|---|---|
| **Realism level** | **Stylised painted** — soft volumetric shading, painted highlights, no lineart, no cel bands |
| **Medium** | Painted raster, high resolution. **Not pixel art**, not vector. |
| **Proportions** | **Heroic-realistic** for the captain (~7.5 head, broad shoulders, expressive face). **NOT chibi** — this is the loudest difference from the sibling projects. Ships and islands are realistic-proportioned miniature dioramas. |
| **Shape language** | **Rounded and ornate** for everything the player touches (buttons, frames, coins); **angular and jagged** for perils (volcano, skull rock, storm). The contrast *is* the risk signal. |
| **Detail density** | **Low on UI, high on hero art.** Backgrounds and the captain may be rich; nothing in the interaction layer competes with them. |
| **Outlines** | **None as lineart.** Forms read through light and shadow. UI elements instead carry a **carved gold border** — that is structure, not outline. |
| **Lighting** | **Baked into the art.** Single warm key (sunset or lantern) from low and behind. Rim light on every hero subject to lift it off the navy. No runtime 2D lights except glow VFX. |
| **Rendering signature** | Deep navy field, gold rim light, soft bloom on anything valuable |

**In one line:** *hot gold on deep navy, ornate and readable, with the sea pushed back so the three
islands stay in front.*

---

## Palette

Every colour comes from this table or is a shade of it. No new hues without a deviations-log entry.

### Core

| Role | Hex | Use |
|---|---|---|
| **Abyss navy** | `#0A1526` | The page behind everything; darkest structure |
| **Deep sea blue** | `#12294A` | Panel wells, inactive surfaces, sky at night |
| **Hull brown** | `#4A2E16` | Wood panels, frames, top bar, bottom nav |
| **Dark hull** | `#2A1810` | Under-bevel on wood, panel shadow |
| **Gold bright** | `#F5C542` | Trim, numbers of value, the logo, multipliers |
| **Gold mid** | `#E0A028` | Body of any gold element |
| **Gold shadow** | `#8B5A16` | **Under every gold element.** Gold is never flat. |
| **Gold highlight** | `#FFE9A0` | The single hot specular on gold |
| **Parchment** | `#FFF4DC` | Primary text on dark |
| **Sea teal** | `#3FA9C9` | Ocean highlights, foam edge, water glow |
| **Ocean mid** | `#1E5F7A` | Ocean body |

### Semantic — reserved, never decorative

| Meaning | Hex | Where |
|---|---|---|
| **Go / positive action** | `#4CAF3E` body, `#6FCF4A` top, `#2A7A1E` border | PLAY, SAIL ON, COLLECT, TRY AGAIN |
| **Peril / loss** | `#E03B2E` body, `#A8221A` border, `#FF2D20` glow | Danger reveal, Lose screen, destructive confirm |
| **Navigation / secondary** | `#2E7FD4` body, `#174E8C` border | BACK HOME, PLAY AGAIN, LEADERBOARD, SHIPS |
| **Value / reward** | `#F5C542` gold | Coins, wins, multipliers, chests |
| **Rare reward** | `#7B3FA0` purple | Wheel rare segments, gems, 2× XP badge |
| **Safe isle confirmed** | `#F5C542` gold rim glow | The chosen isle after a safe reveal |

### Colour discipline

1. **Green is the one action that moves you forward.** One green button per screen, maximum.
   Two greens in a view means one of them is wrong.
2. **Gold means value.** Gold on something worthless is a lie the player learns to distrust.
3. **Gold always has `#8B5A16` beneath it and `#FFE9A0` on top.** Flat gold reads as yellow
   plastic. This one rule does most of the "premium" work.
4. **Red is only ever peril.** Never a highlight, never a badge, never a decorative accent.
5. **Blue is navigation, not action.** Blue never performs the primary verb of a screen.
6. **Purple is rarity only** — wheel and gems. Nowhere else.

---

## Readability rules — the 2D non-negotiables

1. **The three isles must be distinguishable in under half a second**, and the peril must **not**
   be distinguishable at all before reveal. Covered isles are visually identical — the silhouette
   must not leak the answer.
2. **The current multiplier and the potential win are the game state.** If a player has to hunt for
   either, the HUD has failed.
3. **The ocean is pushed back** — lower contrast and lower saturation than anything interactive.
   Squint test: isles, ship, buttons and numbers survive; waves do not.
4. **Every hero subject carries a rim light**, because everything sits on deep navy and would
   otherwise sink into it.
5. **Coin amounts read at a glance**, with thousands separators, at the smallest supported size.
6. **Test on iPhone SE class (750×1334) and a notched profile**, not just 1080×1920.

---

## Audio style

- **Style:** live-sounding orchestral-nautical — fiddle, concertina, hand drum, low strings, rope
  and timber creak. Recorded, not chiptune, not synthetic.
- **Space:** open and salty, medium reverb — a deck at sea, not a hall.
- **Punch:** restrained. A satisfying *thunk* and *chime*. **Never a slot-machine payout cascade.**
- **Music:** one looping bed on Main Menu, a lower-energy one on Gameplay.

**The most important audio decision: the sail goes quiet.** When the ship commits to an isle the
music ducks and there is a beat of near-silence before the reveal. That silence is the tension, and
it is worth more than any win sound.

**The peril sound is short and soft-edged** — a dull timber crack and a wave, not a shriek.

---

## STYLE PREFIX

Paste **verbatim** into every prompt. Do not paraphrase, do not summarise.

> premium mobile game art, painted stylised 2D illustration, pirate adventure theme, rich warm gold
> and deep navy blue palette, soft volumetric shading, dramatic warm rim lighting, glossy polished
> finish, no outlines, no cel shading, clean readable silhouette, high quality mobile game asset,
> centred single subject, transparent background, no text, no watermark

**For the captain, append:**

> heroic stylised pirate captain, adult male, confident warm grin, dark curly hair and full beard,
> black tricorn hat with skull and crossbones, red naval coat with gold trim and epaulettes, cream
> shirt, brass spyglass raised to one eye, upper body three-quarter view

**For a ship, append:**

> side-view wooden pirate galleon sailing on a small crest of foaming water, three masts, full
> sails, rigging, pirate flag at the top mast, game icon proportions, slight three-quarter angle

**For an isle, append:**

> small circular island diorama floating on turquoise water, three-quarter top-down view, rocky
> base visible beneath the waterline, game icon proportions, isolated on transparent background

**For a UI frame or button, append:**

> ornate carved dark wood panel with polished gold beveled border and gold corner rivets, subtle
> inner shadow, mobile game UI element, front-facing flat-on view, no perspective

---

## NEGATIVE PREFIX

Paste into **every** generation. Generators drift to these by default, every single time.

> photorealistic, 3d render, cgi, octane, unreal engine, flat vector, corporate illustration, cel
> shaded, thick black outlines, anime, chibi, cute cartoon, pixel art, low poly, grimdark,
> desaturated, muted, horror, gore, blood, rotting, zombie, scary skeleton, casino chips, playing
> cards, slot machine, roulette, dollar sign, currency symbol, text, letters, numbers, words,
> watermark, signature, logo, ui mockup, drop shadow on transparent background, busy cluttered
> background, multiple subjects, collage, sheet of variations

**The line to hold:** **warm, rich and adventurous — never a casino floor, and never a horror film.**

---

## Technical constraints

- **Base resolution:** 1080×1920 portrait · stretch `canvas_items` · aspect `expand`
- **Texture filter:** **Linear + mipmaps**, project-wide. Painted art — Nearest will alias it.
- **Not pixel art:** no integer scaling, no pixel snapping.
- **SafeArea:** every screen. Nothing interactive under the notch or the home indicator.
- **Format:** PNG, RGBA8, transparent except backgrounds. Generate at 2× and downsample.
- **No baked text in any asset except the logo.** Every number and word on screen is a Godot
  `Label`, so copy can change without regenerating art. This is also what keeps the mockup's
  "Tiger Coins" text out of the build.

### Sprite manifest

| Asset | File | Size | Alpha |
|---|---|---:|---|
| Logo | `art/brand/logo.png` | 900×540 | ✔ |
| Captain (main menu) | `art/chars/captain_default.png` | 800×900 | ✔ |
| Captain variants ×3 | `art/chars/captain_{iron,golden,ghost}.png` | 800×900 | ✔ |
| Ships ×4 | `art/ships/ship_{starter,black_pearl,golden_galleon,ghost}.png` | 600×500 | ✔ |
| Safe isles ×5 | `art/isles/isle_{palm,treasure,jungle,golden_chest,calm_bay}.png` | 512×512 | ✔ |
| Perils ×6 | `art/perils/peril_{pirate_attack,kraken,storm,whirlpool,skull_island,volcano}.png` | 512×512 | ✔ |
| Covered isle | `art/isles/isle_covered.png` | 512×512 | ✔ |
| Menu background | `art/bg/bg_menu.png` | 1080×1920 | ✘ |
| Gameplay ocean | `art/bg/bg_ocean.png` | 1080×1920 | ✘ |
| Win background | `art/bg/bg_win.png` | 1080×1920 | ✘ |
| Lose background | `art/bg/bg_lose.png` | 1080×1920 | ✘ |
| Coin | `art/ui/coin.png` | 256×256 | ✔ |
| Chest closed/open/reward | `art/ui/chest_{closed,open}.png` | 512×512 | ✔ |
| Wheel base + pointer | `art/ui/wheel_{base,pointer}.png` | 1024×1024 / 128×160 | ✔ |
| Power-up icons ×3 (on round navy medallions) | `art/ui/pu_{reveal,shield,skip}.png` | 256×256 | ✔ |
| Ornate stat panel (9-patch) | `art/ui/panel_ornate.png` | 512×341 | ✔ |
| Wood multiplier plaque (9-patch) | `art/ui/plaque_wood.png` | 512×192 | ✔ |
| Toggle switch on/off (procedural, forge_buttons.py) | `art/ui/toggle_{on,off}.png` | 132×76 | ✔ |
| Button plates ×6, soft matte (+derived `_pressed`) | `art/ui/plate_{green,navy,red,purple,tide,wood}.png` | 216×144 | ✔ |
| Wheel ring (ship's wheel, hollow centre) | `art/ui/wheel_ring.png` | 1024×1024 | ✔ |
| Wheel hub (compass medallion) | `art/ui/wheel_hub.png` | 512×512 | ✔ |
| Nav icons ×7 | `art/ui/ic_{home,settings,chest,wheel,trophy,ship,captain}.png` | 128×128 | ✔ |
| Wood panel (9-patch) | `art/ui/panel_wood.png` | 512×256 | ✔ |

**Buttons and simple panels are `StyleBoxFlat` in-engine, not sprites** — resolution-independent,
recolourable, and free. Only the ornate wood frame is a 9-patch texture.

**Fonts: two maximum — settled.** **Lilita One** (OFL, bundled at `art/fonts/`) is the display
face for headers, buttons and numbers; **Nunito** at weight 700 (OFL, variable, bundled) is the
body face. Wired in `tools/forge_theme.gd`. Neither ships tabular figures; the purse count-up
pop animation masks the width jitter, accepted deviation.

---

## Enforcement — before approving ANY asset

1. Was the **STYLE PREFIX used verbatim**, plus the NEGATIVE PREFIX?
2. Does every colour come from the **palette table**?
3. Does gold have **`#8B5A16` beneath and `#FFE9A0` on top**?
4. Is the captain **heroic-proportioned and grinning** — not chibi, not grim?
5. Does the **silhouette read** at actual game size on top of `bg_ocean`?
6. Is there a **rim light** lifting it off the navy?
7. Is the **detail density** low enough not to fight the UI?
8. Is there **any baked text**? (Logo excepted.) → reject.
9. Any **casino or real-money signifier** (chips, cards, `$`, reels)? → reject.
10. Any **horror signifier** (gore, rot, menacing skeleton)? → reject.
11. Held next to an already-approved asset — **same world?**

**If it does not match, regenerate. Do not accept it.** One accepted mismatch lowers the bar for
the next, and within twenty assets the style is gone.

---

## Deviations log

**Keep this short. A long list means the style is failing.**

| Asset | Deviation | Why approved |
|---|---|---|
| `logo.png` | Contains baked text, against the no-text rule | It is a wordmark; the words *are* the asset. Generated separately and inspected character-by-character. If the generator garbles the lettering, fall back to the ornament (hat + ribbon + wheel) as art with the words set in the display font as Godot `Label`s. |
