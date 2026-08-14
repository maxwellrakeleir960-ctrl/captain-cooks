# ICEBOX — Captain Cooks

Ideas captured but **deliberately not being built**. Nothing here is a commitment. When a new
idea arrives mid-phase it lands here, not in the build — see `CLAUDE.md` → Workflow.

Each entry says what it is, why it is out, and what would have to be true to bring it in.

---

## Out because it touches the compliance line

### Shop / coin packs
The reference mockup shows a **SHOP** button. It is not in v1 and the button is not built.

**Why out:** a shop implies a purchase, and there is no purchase in this product. Even a
"free" mock shop that just adds coins invites a reviewer to ask what is being sold, on a title
that is already flagged as simulated gambling.

**To bring it in:** a decision that mock packs (cost nothing, add coins locally, no IAP entry
in the store listing) are worth the review risk. Cleobetra Gold ships one; the precedent
exists. Would need its own compliance copy pass.

### Second-chance revive
Watch-an-ad or spend-coins to un-sink a voyage.

**Why out:** ads are a monetisation surface we do not have, and a coin-priced revive weakens
Pillar 3 (*sinking is cheap and fast*) — the loss is supposed to be over in seconds.

---

## Out because of scope

### Backend, accounts, online leaderboard
v1 is fully offline. `Records` already routes every value through
`submit(board_id, value)` with a `StringName` board id, so swapping the local store for Game
Center or Play Games is one class and no screen changes.

**To bring it in:** Phase 4+ complete, and a real reason to want cross-device progress.

### Tutorial / first-run flow
Currently the Settings screen carries a HOW TO PLAY card and that is all.

**Why out:** the game is three islands and two buttons. A tutorial would be longer than the
thing it explains. **To bring it in:** playtesting shows people not understanding COLLECT.

### Achievements screen
Two unlock conditions (`golden_cook`, `ghost_captain`) are already achievement-shaped. A
screen listing them is a natural next step, not a v1 need.

### More stages / branching voyages
5 stages, 3 islands, fixed. Anything wider is a different game — Pillar 1.

### Ship and captain gameplay effects
Cosmetic only in v1, and both screens say so on the face. Giving the Golden Galleon a bonus
multiplier turns cosmetics into a power ladder and changes the maths in `GDD.md` §5.

### Seasonal events, limited-time isles, battle pass
Live-ops features for a game that has players. Not before it has players.

---

## Out because it needs a decision first

### The balanced multiplier curve
`data/voyage_rules_balanced.tres` is **already built and shipping alongside the default**. It
is not enabled. Swapping it is a one-line change in `Ledger.RULES_PATH`.

**Why not decided:** the spec's curve is solvable (collect at stage 1 is strictly optimal —
`GDD.md` §5 has the table). That is the user's call, not a bug to silently fix.

### Per-island multipliers
The mockup shows the three islands offering *different* multipliers (1.5× / 2.0× / 3.0×). The
written spec is stage-based, so all three islands at a stage pay the same and the build shows
the same number on each.

**To bring it in:** it would add a second simultaneous decision (which island pays more vs
which is safe), which is a Pillar 1 violation as written — unless risk varies with reward,
which is a genuinely different and possibly better game. Worth a real design conversation.

---

## Out because the spec named a different fleet

### The red-sailed skull ship from the reference sheet
The sheet's ships row shows black / red / cream ships; the written spec names the fleet as
Starter, Black Pearl, Golden Galleon, Ghost Ship — so gold and ghost took the last two slots
and the red raider was never mapped. **To bring it in:** generate its side + stern + turn set
(3 Scenario calls, prompts exist) and add a fifth `FleetEntry`. The Ships screen and unlock
plumbing already handle any number of entries.

## Out because it is polish

- Parrot companion reacting on the menu (art already generated, unused)
- Ship trail that persists between stages, drawing the voyage's route
- Isle-specific reveal animations (volcano erupting, kraken rising) rather than one shared beat
- Haptics on reveal, with a settings toggle
- Localisation — English only in v1
- Landscape layout (the written spec asked for it, the mockups are portrait, portrait won)

## Deferred from the preview-parity pass (2026-08-10)

- **Menu button icons** — the mockup's DAILY CHEST / SPIN WHEEL / LEADERBOARD buttons carry small
  icons. Needs 4-5 dedicated 128px icons (chest, wheel, trophy, ship, captain) generated to
  STYLE.md before the buttons get them; text-only buttons ship meanwhile.
- **Captain hero cutout** — `captain_default.png` has a baked scenic background whose straight
  bottom edge shows on Boot/Main Menu. Regenerate as a transparent bust when captains are next
  touched (captains marked "ready" for now).
- **Wheel per-segment reward icons** — mock shows tiny icons in the wedges; drawn wheel ships
  with colour-coded wedges + numbers instead.
- **Purse "+" affordance** — routes to the free Daily Chest; flagged by the compliance audit as a
  possible store-pattern lookalike. Decide with store screenshots in hand.
