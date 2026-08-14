# CLAUDE.md — Captain Cooks

Project instructions for Claude Code. Loaded on every message — keep it lean.
Detail lives in the skills and in the sibling documents; this file routes to them and states the
rules that apply everywhere.

---

## Project

| | |
|---|---|
| **Name** | Captain Cooks |
| **Genre** | Social-casino-style **pick-one-of-three** risk game. **Virtual coins only.** |
| **Core loop** | Set bet → pick an isle → ship sails → safe or peril → **sail on or COLLECT** |
| **Dimension** | **2D**, single-screen, UI-driven. No scrolling world, no physics, no camera work. |
| **Engine** | **Godot 4.7**, **Mobile** renderer |
| **Platforms** | **iOS and Android**. Not desktop, not web. |
| **Orientation** | **Portrait only**, locked. 9:16. |
| **Base resolution** | **1080×1920**, stretch `canvas_items`, aspect `expand`, SafeArea on every screen |
| **Language** | English only |
| **Backend** | **None in v1.** Everything is local. Leaderboard is on-device. |

### The compliance line — not decoration

**Virtual Gold Coins only. Nothing goes in, nothing of value comes out.** No IAP, no cash-out, no
prizes, no redemption, no sweepstakes, no crypto, no real-world reward of any kind.

**Wording is as binding as mechanics.** These words appear nowhere on any **player-facing
surface** — UI text, store copy, asset filenames, screenshots, release notes:

> cash out · cashout · withdraw · deposit · payout · redeem · prize · crypto · wager · real money · jackpot

The one sanctioned exception is the disclaimer itself, which must say "No **real money** or
real-world prizes."

**Internal identifiers are scoped out of that ban**, because no reviewer reads a variable
name as store copy. `Voyage.payout` is the amount a collect pays into the purse and keeps
that name. If it ever reaches a `Label`, it has become copy and the ban applies again.

**"Collect" means collecting virtual Gold Coins into a virtual balance. Nothing else.** Coins render
with the gold-coin sprite, never `$` or `€`.

The disclaimer is mandatory on **Main Menu, Win, Lose, Daily Chest, Daily Wheel, and Settings**:

> Gold Coins are for entertainment only. No real money or real-world prizes.

Apple and Google both classify this as **simulated gambling** — expect a 17+ / Mature rating.

### Currency naming — settled

The currency is **Gold Coins**, everywhere, forever. The reference mockups say "Tiger Coins" in
their footer; that is leftover text from another project. **No generated art contains baked text**
(logo excepted), so this conflict cannot leak into the build.

### Project documents

| File | What it is |
|---|---|
| `GDD.md` | The full design — rules, the maths, every screen, and the open questions |
| `STYLE.md` | Art bible. **Must be read before any asset is generated.** |
| `ROADMAP.md` | The ordered phase plan |
| `ICEBOX.md` | Ideas captured but deliberately not built. New ideas go here, not into the build. |
| `ART_PROMPTS.md` | The per-asset prompt cards, all inheriting the STYLE PREFIX |

### The pillars — every decision serves one

1. **One decision, three doors.** The game is *which isle*, then *sail on or collect*. A second
   simultaneous decision makes it a different game.
2. **The risk must be legible.** The player always sees the multiplier they hold, what the next
   isle pays, and what they forfeit by sailing on. Never hide the stake.
3. **Sinking is cheap and fast.** A lost voyage costs one bet and ends in seconds. The next voyage
   is one tap away. **The peril must disappoint, not frighten.**
4. **Virtual coins, honestly.** No real-money framing, in mechanics, art, or copy — ever.

---

## ⚠️ Code style — this project is deliberately NOT the sibling projects

Captain Cooks shares an owner with *Cleobetra Gold* and *The King Maker*. It must not share their
code. Do not port files, do not mirror their structure, and do not reuse their vocabulary. The
divergence is intentional and is enforced in review.

| Concern | Sibling projects do | **Captain Cooks does** |
|---|---|---|
| Event bus | `SignalBus` autoload | **`Crier`** — one autoload, past-tense signal names |
| Player state | `PlayerData` + `SaveManager`, two autoloads | **`Ledger`** — one autoload; persistence is an inner `Purser` class |
| Save format | JSON dictionary | **`ConfigFile`**, sectioned INI at `user://captains_log.cfg` |
| Screen routing | `ScreenManager` | **`Helm`** |
| Audio | `AudioManager` | **`Shanty`** |
| Round logic | one `scripts/game_engine.gd` god-object | **`src/voyage/`** — `Voyage` · `Chart` · `Isle` · `Peril`, four small classes |
| Folders | `scripts/`, `scenes/screens`, `scenes/components`, `resources/`, `assets/` | **`src/`, `ui/screens`, `ui/parts`, `world/`, `data/`, `art/`** |
| Node access | `$Path/To/Node` | **`%UniqueName`**, always |
| Art safety net | `SpriteImage` | **`ArtFrame`** |

**Naming idiom, applied everywhere:**

- **Signals are past-tense facts:** `voyage_begun`, `isle_revealed`, `treasure_banked`,
  `voyage_sunk`, `purse_changed`, `rank_advanced`. Never `on_*`, never imperative.
- **Methods are domain verbs:** `begin_voyage()`, `choose_isle()`, `bank_treasure()`,
  `scuttle()`. Not `start_round()` / `pick_tile()` / `cash_in()`.
- **Domain nouns over generic ones:** purse (not balance), rank (not level), peril (not trap),
  isle (not tile), voyage (not round), fleet (not inventory), log (not save).
- **`class_name` on every script that is a type.** Enums are nested (`Isle.Kind`, `Peril.Kind`).
- **Private helpers are `_lower_snake`**, and they come after the public API, not before.

**No comments in `.gd` files. None.** No inline `#`, no `##` doc comments, no section
banners. The naming carries the meaning — if a line needs explaining, rename until it does
not, or put the reasoning in `GDD.md`. This overrides `godot-gdscript-conventions`, which
asks for `##` doc comments. **Comments in `.java`, `.mm`, `.py`, `.sh` and `.xml` are still
wanted** — the ban is GDScript-only.

---

## Universal rules

**Y points DOWN.** `Vector2.UP` is `(0, -1)`.

**This is a UI game.** Nearly everything is a `Control` under a `CanvasLayer`. Anchors and
containers only — **never hardcode a position**. Nothing is laid out for exactly one screen size.

**SafeArea is not optional.** Top bar and bottom actions respect
`DisplayServer.get_display_safe_area()`. Test a notched profile *and* a flat one.

**Texture filter: Linear + mipmaps, project-wide.** This is painted art at high resolution, **not
pixel art** — Nearest will alias it badly.

**The voyage logic is pure.** Everything under `src/` extends `RefCounted` or `Resource`, holds
**no** node references, touches **no** UI, and takes an **injected `RandomNumberGenerator`** so
tests can seed it. Peril placement, multiplier lookup, win maths, bet clamping — all live there and
nowhere else. **Round logic in a screen script is a bug.**

**Coins are `int`, always.** Purse, bets and wins are integers. Multipliers are floats, converted
exactly once at the end with `floori()`. Never store coins as float, never compare them as float.

**Static typing always.** Every variable, parameter and return value is typed. No bare `var`.

**Call down, signal up.** Screens never reach into each other. Cross-screen changes go through
`Crier`. No `get_parent().get_parent()` chains, ever.

**Tunables are data.** Multipliers, stage count, bet limits, daily rewards, rank curve, unlock
levels — all `@export` on a `Resource` in `data/`. **Tuning these numbers is the game.** Never
hardcode a balance number in a screen script.

**Content has stable IDs.** Ships, captains, rewards and perils are `StringName` ids that must
never be renamed — a rename breaks every captain's log that contains it.

**Every log write is atomic.** Write temp, then rename. A crash mid-save must never cost a player
their purse, because their purse is the whole progression.

**Every asset inherits from `STYLE.md`.** No asset is generated from a bare description — the style
prefix is pasted verbatim into every prompt, plus the negative prefix.

**Don't report success on unrun code.** Run it, read the output, screenshot it. If something could
not be verified, say so plainly.

**Flag what needs human judgement.** Tests verify logic, never *feel*. State what was tested and
what the user must play and judge.

---

## Workflow

**New ideas go to `ICEBOX.md`, not into the build.** If I propose something outside the current
phase, write it to the icebox and say so. Do not build it.

**Greybox before art.** The voyage must be fun as coloured rectangles before a sprite lands.

**Never weaken a test to make it pass.** Fix the code.

**Never delete or overwrite work without asking** — especially art and scenes.

---

## Build & Run

Godot 4.7 lives at `~/Programs/Godot/Godot_v4.7-stable_linux.x86_64`
(override with `GODOT=/path/to/godot`).

```bash
./run.sh              # run the game windowed
./run.sh --check      # headless script/scene parse check, no window
./run.sh --test       # run the GUT suite headless
./run.sh --shot out.png   # run, screenshot, quit
```

This machine is **Linux** — editing, running and **Android** export work here. **iOS export is
macOS-only** (Apple toolchain); the iOS preset is committed and correct but cannot be built here.

---

## Skills — consult before writing, not after

| Skill | When |
|---|---|
| `godot-ui-ux` | **The primary skill here.** Every screen is Control nodes |
| `godot-gdscript-conventions` | Any `.gd` file |
| `godot-scene-architecture` | New scenes, autoloads, where a system lives |
| `godot-save-system` | The captain's log — all persistence |
| `godot-art-direction` | **Before generating or approving ANY asset** |
| `godot-2d-assets` | Import flags, atlases, `AnimatedSprite2D`, audio import |
| `godot-game-feel` | The sail, the reveal, the coin burst, the sink |
| `godot-vfx` | Glow, confetti, kraken tentacles, storm |
| `godot-audio-design` | SFX, music bed, buses behind the toggles |
| `godot-testing` | `src/` must be covered by GUT |

**Not used:** every `godot-3d-*` skill · `godot-2d-player-controller` (the ship tweens between
fixed anchors, there is no controller) · `godot-level-design` · `godot-enemy-ai` ·
`godot-multiplayer` · `godot-procedural-generation` · `godot-inventory-crafting` ·
`godot-building-system`.

---

## Structure

```
res://
├── autoload/
│   ├── crier.gd          # cross-screen signals only, no state
│   ├── ledger.gd         # purse, rank, fleet, daily, records, options + inner Purser (ConfigFile I/O)
│   ├── helm.gd           # screen routing and transitions
│   └── shanty.gd         # buses; sound / music toggles
├── src/
│   ├── voyage/           # Voyage · Chart · Isle · Peril — pure, injected RNG, unit-tested
│   ├── progress/         # RankBook (xp → rank), Records (leaderboard maths)
│   └── data/             # Resource subclasses: VoyageRules, RankTable, FleetEntry, RewardTable
├── ui/
│   ├── screens/          # boot, main_menu, gameplay, win, lose, daily_chest,
│   │                     # daily_wheel, leaderboard, ships, captains, settings
│   └── parts/            # art_frame, safe_frame, purse_bar, bet_dial, power_up_tray,
│                         # stat_tile, top_bar, sea, spin_wheel, count_up, disclaimer, deck
├── world/                # voyage_scape (the living voyage scene), ship_rig, isle_berth
├── data/                 # .tres tunables — voyage_rules, rank_table, fleet, rewards
├── art/                  # see STYLE.md for the manifest
├── audio/
└── test/                 # GUT — src/ coverage is mandatory
```

Group by **feature**, keep `.tscn` and `.gd` together.

**`ArtFrame` is the only way art enters a screen.** It wraps `TextureRect`; when the texture is
missing it draws a labelled placeholder rather than erroring. This is what lets the game run
end-to-end before any art exists — **never `load()` an art path directly in a screen script.**

---

## Project-specific notes

<!-- Add a line here whenever Claude is corrected on the same thing twice. -->

- Coins always render with the coin sprite and thousands separators (`12,500`), never a raw int
  and never a currency symbol.
- The multiplier curve in `GDD.md` §5 is **solvable as specified** — collecting at stage 1 is
  strictly optimal. The spec's numbers ship as the default; the derived flat-return curve is in
  `data/voyage_rules_balanced.tres` behind a one-line swap. Do not silently "fix" the defaults.
- The peril reveal is **red, brief, and over**. If the Lose screen feels punishing, Pillar 3 is
  broken.
