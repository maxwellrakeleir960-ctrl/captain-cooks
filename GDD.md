# GAME DESIGN DOCUMENT — Captain Cooks

**Title:** Captain Cooks
**Tagline:** Pick. Risk. Discover Treasure.
**Genre:** Social-casino-style pick-one-of-three risk game — **virtual Gold Coins only**
**Platform:** iOS and Android. Not desktop, not web.
**Perspective:** 2D, single-screen, **portrait 9:16**, UI-driven
**Players:** Single-player, offline. **No backend in v1.**
**Engine:** Godot 4.7, Mobile renderer

> Compliance is a design constraint, not a footnote. Nothing of value goes in; nothing of value
> comes out. See `CLAUDE.md` → *The compliance line*, and §16 below.

---

## 1. Vision

> **Three islands. One of them will sink you. The only question the game asks is: is what you
> already hold worth more than what the next island might pay?**

The player is a pirate captain sailing a five-leg voyage. At each leg, three islands sit on the
horizon. Two hide treasure, one hides a peril. Pick well and the multiplier climbs. Pick wrong and
the voyage ends. Collect at any time and the Gold Coins are banked.

The fantasy is not gambling. It is **nerve** — the half-second after the ship commits to an island
and before the island reveals itself.

### Pillars

1. **One decision, three doors.** Pick an isle, then sail on or collect. Nothing else.
2. **The risk must be legible.** The multiplier held, the multiplier offered, and the coins
   forfeited by sailing on are always on screen.
3. **Sinking is cheap and fast.** One bet, a few seconds, and the next voyage is one tap away.
4. **Virtual coins, honestly.** No real-money framing anywhere.

---

## 2. Core loop

> **Set bet → tap PLAY → pick an isle → ship sails → reveal → sail on or COLLECT → repeat.**

```
  ┌─────────┐   ┌───────────┐   ┌──────────┐   ┌───────────┐
  │ SET BET │──▶│ PICK ISLE │──▶│  REVEAL  │──▶│  COLLECT  │
  │         │   │  (3 doors)│   │ safe/peril│  │ (bank it) │
  └─────────┘   └─────┬─────┘   └────┬─────┘   └─────┬─────┘
       ▲              │ ▲            │ peril         │
       │              └─┘ safe       ▼               │
       │           (stage + 1)  ┌─────────┐          │
       └────────────────────────┤  SUNK   │◀─────────┘
                                └─────────┘
```

**Session length:** one voyage = 8–35 seconds. One sitting = 2–5 minutes.

**The pressure is the number already on the table.** There is no timer and there will never be one.

---

## 3. Moment-to-moment

- **Verbs:** tap an isle · tap COLLECT · tap ± to size the bet · tap a power-up. Nothing else.
- **The ship is not driven.** It tweens from its anchor to the chosen isle. There is no character
  controller, no physics, no camera.
- **What must feel good:**
  - **The commit** — the isle lifts and glows the instant it is tapped, before anything resolves.
  - **The sail** — ~700 ms of travel with a wake trail and a rising rope-creak. **The music ducks.**
  - **The reveal** — a beat of near-silence, *then* the island opens. Never resolve instantly; the
    pause is the game.
  - **The safe isle** — burst of gold light, multiplier counts up, potential win counts up.
  - **The peril** — red flash, screen shake, hard cut. Fast, and over.
  - **The collect** — coins arc into the purse, purse counts up, one chime.

→ `godot-game-feel` carries this game. Read it before building the sail.

---

## 4. Voyage rules

| Rule | Value |
|---|---|
| Starting purse | **10,000** Gold Coins |
| Default bet | **500** |
| Minimum bet | **100** |
| Maximum bet | **10,000** (and never more than the current purse) |
| Bet step | 100 |
| Stages per voyage | **5** |
| Isles shown per stage | **3** — 2 safe, 1 peril |
| Peril chance per stage | **1 in 3** (33.3%) |
| Bet taken | At voyage start, once |
| Collect available | After **at least one** safe reveal |
| Stage 5 | Reaching it safely **auto-collects** at 5.0× |

**Collect pays `floori(bet × multiplier × skip_penalty)`.** The bet is *not* returned on top — the
multiplier is inclusive of stake, so collecting at 1.2× on a 500 bet pays 600.

---

## 5. ⚠️ The multiplier curve — the spec as written is solvable

**The rule that keeps a push-your-luck game honest:** *no stage may be the obviously correct place
to stop.* If a spreadsheet names one stopping point that beats every other, the choice is theatre.

### The specified curve, measured

Survival to stage *n* is `(2/3)^n`. Return if you plan to stop at stage *n* is `(2/3)^n × M(n)`.

| Stage | Multiplier | Survival to here | **Return if you stop here** | Marginal: EV of sailing on |
|---:|---:|---:|---:|---|
| 0 | 1.0× | 100.0% | **100.0%** | ⅔ × 1.2 = **0.80** ✗ worse |
| 1 | 1.2× | 66.7% | **80.0%** ← best | ⅔ × 1.5 = **1.00** ✗ worse than 1.2 |
| 2 | 1.5× | 44.4% | **66.7%** | ⅔ × 2.0 = **1.33** ✗ worse than 1.5 |
| 3 | 2.0× | 29.6% | **59.3%** | ⅔ × 3.0 = **2.00**, but with stage 4's option to continue the full continuation value is **2.22** ✓ better |
| 4 | 3.0× | 19.8% | **59.3%** | ⅔ × 5.0 = **3.33** ✓ **better** |
| 5 | 5.0× | 13.2% | **65.8%** | auto-collect |

**Three honest findings:**

1. **Stage 1 is strictly optimal.** Collect at 1.2× and the house edge is 20%. Every deeper stage
   is worse for the player. A player who always collects at stage 1 loses the least.
2. **Stages 1→2 and 2→3 are strictly bad sails.** The game is telling the player to stop, twice.
3. **Stage 4→5 is genuinely correct**, and 3→4 is better than it looks: the sail itself is
   break-even, but it buys the strictly-good 4→5 sail, so a player already at stage 3 should ride
   to 5 (continuation value 2.22 vs 2.00 collect). The *back half* of the voyage is a ride, not a
   decision — only the front half's stop-at-1 answer needs the balanced curve to fix.

The house edge swings from **20% to 41%** depending on where the player stops. That is not fatal —
this is a free virtual-coin game with no purchase, so the edge only controls how fast the purse
drains and how often the daily chest matters. But it does mean **the front half of the voyage is
not a decision**, and an engaged player will discover that.

### The decision

**The specified numbers ship as the default.** They are yours, they are in
`data/voyage_rules_default.tres`, and this document does not overrule them.

**A derived alternative ships alongside**, in `data/voyage_rules_balanced.tres`, swappable by one
line in `data/` — no code change. It authors only the target return and derives every multiplier:

```
M(n) = TARGET_RETURN / (2/3)^n        with TARGET_RETURN = 0.90
```

| Stage | Exact | **Shipped (rounded)** | Return if you stop here |
|---:|---:|---:|---:|
| 1 | 1.350× | **1.35×** | 90.0% |
| 2 | 2.025× | **2.00×** | 88.9% |
| 3 | 3.038× | **3.00×** | 88.9% |
| 4 | 4.556× | **4.50×** | 88.9% |
| 5 | 6.834× | **6.80×** | 89.6% |

Every stopping point returns 88.9–89.6%. There is no spreadsheet answer, so the choice is real at
every stage, and the edge is a flat and predictable ~11%.

**Open question for the user:** which curve ships to players? Default until told otherwise.

---

## 6. Isles

Each stage draws **2 safe isles and 1 peril**, shuffled into 3 slots. Types are cosmetic — a
Treasure Island and a Calm Bay pay identically. Variety is flavour, and flavour is the reason to
look at the screen.

### Safe isles

| id | Name | Art note |
|---|---|---|
| `palm` | Palm Island | Sandy, three palms, turquoise shallows |
| `treasure` | Treasure Island | Open chest spilling gold on the summit |
| `jungle` | Jungle Island | Dense green, waterfall down the cliff |
| `golden_chest` | Golden Chest Island | Gold-veined rock, chest glowing on top |
| `calm_bay` | Calm Bay | Low sheltered cove, still water, gulls |

### Perils

| id | Name | Reveal beat |
|---|---|---|
| `pirate_attack` | Pirate Attack | Black-sailed raider swings alongside |
| `kraken` | Kraken | Purple tentacles rise and coil the hull |
| `storm` | Storm | Lightning, black cloud, rain sheets |
| `whirlpool` | Whirlpool | Spiral pulls the ship down and under |
| `skull_island` | Skull Island | Skull-shaped black rock, red eye glow |
| `volcano` | Volcano Island | Eruption, lava runs, ash cloud |

**The peril must disappoint, not frighten** (Pillar 3). Red, loud for half a second, then the Lose
screen. No gore, no horror, no lingering.

---

## 7. Power-ups

Earned from the **Daily Wheel only in v1**. Counts persist in the captain's log. There is no way to
buy them — there is no purchase in this game at all.

| Power-up | Effect | When usable |
|---|---|---|
| **Reveal** | Marks one **peril** isle at the current stage, and applies a **cumulative ×0.8** (default curve; ×0.7 balanced) to the final collected win | Stage active, before a pick |
| **Shield** | The next peril reveal is converted into a safe reveal, and the voyage continues. **Only one Shield arms per voyage**, however many are held | Consumed automatically on the peril that would have sunk the voyage |
| **Skip** | Advances one stage without picking. Applies a **cumulative ×0.6** to the final collected win, and **does not unlock COLLECT** — only a real pick does | Stage active, before a pick |

**Design notes (audited 2026-08-10):**
- **Reveal guarantees the stage.** With one peril in three isles, marking it leaves two safe
  picks — the stage is free, not merely improved. Information this strong cannot be priced away
  by revealing differently, so it is priced in coin: the ×0.8 factor keeps a reveal-then-collect
  line at stage 1 below 1.0× (1.2 × 0.8 = 0.96), so it is a safety net, never a money printer.
  Under the balanced curve the factor is ×0.7 for the same reason (1.35 × 0.7 = 0.945).
- **Shield is the emotional one.** It saves a voyage the player had already mourned. Should get
  the loudest feedback in the game. One arms per voyage — hoarded Shields no longer stack into a
  near-riskless ride to stage 5 (which was worth +138% per voyage at optimal play).
- **Skip is a pacing tool, not a strategy.** At ×0.6 it always trails the ⅔-survival sail
  (0.6 < ⅔), and because it earns no safe pick it cannot unlock COLLECT by itself — a
  skip-then-collect at stage 0 was a riskless 96% refund plus free XP.
- Power-ups **cannot stack on one stage** — one per stage, and Shield is passive.

---

## 8. Progression — XP and rank

| Event | XP |
|---|---|
| Voyage played (bet taken) | **+10** |
| Win collected | **+25** |
| Reached stage 5 | **+50** |

Wheel segment **2× XP for 10 minutes** doubles all three while active. The expiry is stored as a
Unix timestamp, so it survives an app restart.

### Rank curve

`xp_to_next(rank) = 100 + 50 × (rank − 1)`

| Rank | Title | XP to next | Cumulative |
|---:|---|---:|---:|
| 1 | **Deckhand** | 100 | 0 |
| 2 | **Sailor** | 150 | 100 |
| 3 | **Treasure Hunter** | 200 | 250 |
| 4 | **Sea Wolf** | 250 | 450 |
| 5 | **Captain** | 300 | 700 |
| 6 | Reef Runner † | 350 | 1,000 |
| 7 | Storm Rider † | 400 | 1,350 |
| 8 | Corsair † | 450 | 1,750 |
| 9 | Buccaneer † | 500 | 2,200 |
| 10 | **Pirate Legend** | 550 | 2,700 |
| 11–14 | Dread Captain † | +50/rank | — |
| 15–19 | Sea Emperor † | +50/rank | — |
| 20 | Ghost Admiral † | — | 10,450 |

† Titles for ranks the brief did not name — invented, and tunable in `data/rank_table.tres`.
The six named in the brief are fixed.

A played-and-collected voyage is **45 XP** (10 + 35); weighting by the ⅔ survival rate, the
realistic expectation is ~33 XP/voyage, so rank 10 is ~80 voyages and rank 20 is ~315. Titles at
13 and 17 break up the long back half.

**Rank rewards are virtual coins and cosmetics only.** Every rank-up grants `100 × rank` Gold Coins.

---

## 9. Ships — cosmetic only

| id | Name | Unlock |
|---|---|---|
| `starter` | Starter Ship | Unlocked from the start |
| `black_pearl` | Black Pearl | Rank **5** |
| `golden_galleon` | Golden Galleon | Rank **10** |
| `ghost_ship` | Ghost Ship | Rank **20** |

Ships change **only** the sprite that sails. No gameplay effect in v1, and the screen says so.

## 10. Captains — cosmetic only

| id | Name | Unlock |
|---|---|---|
| `default` | Default Captain | Unlocked from the start |
| `iron_cook` | Iron Cook | Rank **3** |
| `golden_cook` | Golden Cook | Achievement — bank a voyage at 5.0× |
| `ghost_captain` | Ghost Captain | Rank **15** *and* 100,000 total coins won |

Unlock conditions for `golden_cook` and `ghost_captain` are invented (the brief said "level or
achievements") and are tunable in `data/fleet.tres`.

---

## 11. Leaderboard — local only in v1

Four tracked records, all local, all in the captain's log:

| Record | Definition |
|---|---|
| **Highest win** | Largest single collected amount |
| **Highest multiplier** | Best multiplier ever banked (not merely reached) |
| **Longest safe streak** | Consecutive safe isle reveals **across voyages**. Collecting does not break it; a peril resets it to 0. |
| **Total coins won** | Lifetime sum of collected wins |

> **The streak definition is a design choice.** Read as "safe isles within one voyage" the maximum
> is 5 and it is not a leaderboard. Read across voyages it is unbounded and worth chasing.

**Structured so Game Center / Play Games can be added later:** every record is written through
`Records.submit(board_id, value)` with a `StringName` board id. Swapping the local store for a
platform service is one class, and no screen changes.

---

## 12. Screens

| Screen | Purpose |
|---|---|
| **Boot** | Logo, load the captain's log, 1.2 s minimum, → Main Menu |
| **Main Menu** | Logo, captain art, ship background, purse, 7 buttons, disclaimer |
| **Gameplay** | The voyage |
| **Win** | "Treasure Found!" — coins won, multiplier, XP gained |
| **Lose** | "Danger Strikes!" — bet lost, peril type, XP gained |
| **Daily Chest** | 3 chests, pick one, once per calendar day |
| **Daily Wheel** | 8-segment wheel, spin once per calendar day |
| **Leaderboard** | The four records |
| **Ships** | 4 ships, locked/unlocked, select |
| **Captains** | 4 captains, locked/unlocked, select |
| **Settings** | Sound, music, how to play, reset log, disclaimer |

### Main Menu layout (portrait)

```
┌──────────────────────────────┐  ← SafeArea top
│ 🪙 12,500  +           ⚙     │
│   ╔══ CAPTAIN COOKS ══╗      │
│   ║ Pick. Risk.       ║      │
│   ║ Discover Treasure.║      │
│   ╚═══════════════════╝      │
│   [ captain + ship art ]     │
│                              │
│   ┌────── PLAY ──────┐       │  ← green, the one primary action
│   ┌ DAILY CHEST ┐┌ WHEEL ┐   │
│   ┌ LEADERBOARD ┐┌ SHIPS ┐   │
│   ┌ CAPTAINS    ┐┌SETTINGS┐  │
│                              │
│ Gold Coins are for           │
│ entertainment only. No real  │
│ money or real-world prizes.  │
└──────────────────────────────┘  ← SafeArea bottom
```

### Gameplay layout (portrait) — matches the approved mockup

```
┌──────────────────────────────┐
│ 🏠     🪙 12,500  +     ⚙    │  ← top bar
│ ┌── BET ──┐ ┌ POTENTIAL WIN ┐│
│ │ − 500 + │ │     2,000     ││
│ └─────────┘ └───────────────┘│
│      MULTIPLIER   2.0×       │
│      VOYAGE 3 OF 5           │
│                              │
│    🌋       🏝️       🌴      │  ← 3 isles, tappable
│   1.5×     2.0×     3.0×     │
│                              │
│           ⛵                  │  ← ship, idle bob
│      SAILING TO ISLAND…      │
│      ▓▓▓▓░░░░░░░░░░          │
│ ┌ COLLECT ─┐ ┌── SAIL ON ──┐ │
│ │  2,000   │ │ Choose Island│ │
│ └──────────┘ └─────────────┘ │
│   🔭 2      🛡 1      📜 1    │  ← power-up tray
└──────────────────────────────┘
```

**States of the bottom-right button:** `CHOOSE ISLAND` (waiting for a pick, disabled) →
`SAILING…` (disabled) → next stage. COLLECT is disabled until one safe reveal has happened.

---

## 13. Daily Chest

- **Once per calendar day**, local device date. Stored as `YYYY-MM-DD`.
- Three closed chests. The player picks one. The other two are revealed after, so the player sees
  what they did not take — this is the whole point of a three-chest chest.
- Countdown to local midnight when already claimed.

| Reward | Weight |
|---|---|
| 100 coins | 25 |
| 250 coins | 24 |
| 500 coins | 21 |
| 1000 coins | 16 |
| 1 Reveal | 8 |
| 1 Shield | 6 |

Expected value = **350 coins/day**. Tunable in `data/chest_rewards.tres`.

## 14. Daily Wheel

- **Once per calendar day**, same date rule, separate from the chest.
- 8 equal segments, wheel spins 4–6 full turns and eases into the winning segment. The result is
  **decided first**, then the tween lands on it — never the other way round.

| Segment | Reward |
|---|---|
| 1 | 100 coins |
| 2 | 250 coins |
| 3 | 500 coins |
| 4 | 1000 coins |
| 5 | 1 Reveal |
| 6 | 1 Shield |
| 7 | 1 Skip |
| 8 | 2× XP for 10 minutes |

Equal-weighted. Coin EV ≈ **231 coins/day** plus three power-ups per eight spins.

**Chest + wheel together give ~581 coins/day**, against a default-bet voyage costing 500. The
dailies fund roughly one voyage per day — enough to bring a drained player back, not enough to
remove the reason to play well. A stranded player is never locked out: whenever the purse falls
below the minimum bet, the tide washes it back up to exactly one minimum bet (castaway relief,
applied on the gameplay screen).

---

## 15. Save — the captain's log

`ConfigFile` at `user://captains_log.cfg`. Atomic: write `.tmp`, then rename.

```ini
[log]
version=1

[purse]
coins=12500

[voyage]
active=true             ; a voyage waiting on deck — Main Menu offers CONTINUE VOYAGE
bet=500
stage=2
safe_picks=2
payout_factor=1.0
shields=0
realm=1
spread=0:palm:veiled_a:|1:kraken:veiled_b:|0:jungle:veiled_c:r

[rank]
level=7
xp=180
xp_boost_until=0        ; unix seconds, 0 = inactive

[fleet]
ship=black_pearl
captain=iron_cook
ships_unlocked=starter,black_pearl
captains_unlocked=default,iron_cook

[powerups]
reveal=2
shield=1
skip=1

[daily]
chest_claimed=2026-08-04
wheel_spun=2026-08-03

[records]
highest_win=18000
highest_multiplier=5.0
longest_streak=14
total_won=142300
current_streak=3

[options]
sound=true
music=true
```

**Versioned from day one.** `version` is read before anything else; an unknown version loads
defaults rather than crashing. A missing file is not an error — it is a new captain.

---

## 16. Compliance

**Always visible** on Main Menu, Win, Lose, Daily Chest, Daily Wheel and Settings:

> Gold Coins are for entertainment only. No real money or real-world prizes.

**Banned from every surface** — UI, copy, comments, filenames, commits:

> cash out · withdraw · deposit · payout · redeem · prize · crypto · wager · real money · jackpot

**"Collect" means moving virtual Gold Coins into a virtual purse.** There is no other meaning in
this product.

- No IAP. No shop that takes anything. The `+` beside the purse opens the Daily Chest, **not** a
  store. *(The reference mockup shows a SHOP button — see `ICEBOX.md`; not in v1.)*
- No currency symbols, ever. Coins render with the coin sprite.
- Expect **17+ / Mature** ratings on both stores, and declare simulated gambling.

---

## 17. Out of scope for v1

Recorded in `ICEBOX.md`, deliberately not built: shop/coin packs, any backend or online
leaderboard, achievements screen, tutorial flow, more than 5 stages, ship/captain gameplay effects,
localisation, haptics settings, second-chance revive, seasonal events.

---

## 18. Open questions

1. **Which multiplier curve ships?** §5 — default (as specified) or balanced (derived). Default
   until told.
2. **Is Skip's 20% penalty per use or once?** Built as **cumulative per use**; say if it should be
   a flat one-time 20%.
3. **The reference mockup shows a SHOP button.** Omitted from v1 — a shop implies purchase, and
   there is none. Confirm.
4. **Should the streak be within-voyage or across voyages?** Built across voyages (§11).
