# captaincooksthegame.com

The marketing and legal website for the Captain Cooks app. Plain static HTML and
CSS — no framework, no build step, no dependencies, no third-party requests at
runtime.

## Why this exists

The shipped game hard-codes two URLs that must resolve, or the Terms and Privacy
links in the age gate and in Settings lead nowhere:

| URL | Linked from |
|---|---|
| `https://captaincooksthegame.com/terms` | `ui/screens/age_gate.gd:3`, `ui/screens/settings.gd:3` |
| `https://captaincooksthegame.com/privacy-policy` | `ui/screens/age_gate.gd:4`, `ui/screens/settings.gd:4` |

Both open in the native in-app WebView via `Porthole.show_page()`
(`autoload/porthole.gd`). **If either URL is renamed here, the game must be
rebuilt** — the paths are constants in the GDScript, not configuration.

Both stores also require a reachable privacy policy and a support contact, which
this site supplies.

## Routes

Every page is `<route>/index.html`, so URLs are path-based with no extension and
no rewrite rules are needed on any host.

| Route | File |
|---|---|
| `/` | `index.html` |
| `/terms` | `terms/index.html` |
| `/privacy-policy` | `privacy-policy/index.html` |
| `/responsible-play` | `responsible-play/index.html` |
| `/contact` | `contact/index.html` |
| 404 | `404.html` |

## Running it locally

```bash
python -m http.server 8000 --directory website
```

Then open <http://localhost:8000/>. Python's server resolves `/terms` to
`terms/index.html` the same way a production host will.

## Rebuilding the images

All imagery is derived from the game's own `art/` tree. The build script copies,
downscales and re-encodes it; it never writes back to `art/`.

```bash
python website/tools/build_assets.py
```

It produces `assets/img/*.webp`, the favicon set, `og-image.jpg` and the
self-hosted fonts, and prints a size report flagging anything over 200 KB. It is
deterministic, so re-run it whenever the game art changes.

## Deploying

Upload the contents of `website/` to the web root. Nothing needs compiling.

- **Cloudflare Pages / Netlify / Vercel** — set the publish directory to
  `website` and leave the build command empty.
- **GitHub Pages** — publish the `website/` folder; `404.html` is picked up
  automatically.
- **nginx / Apache / S3** — serve the folder as-is. Directory indexes must be
  enabled (`index.html`), which is the default everywhere.

The only host-level setting worth checking is that `/terms` (no trailing slash)
redirects to or serves `/terms/` — every host listed above does this by default,
and the game links the no-slash form.

## The contact form

`/contact` is deliberately a **demonstration**. `assets/js/contact.js` validates
in the browser and then shows a success panel; it makes **no network request of
any kind**. This is what lets the privacy policy state truthfully that the site
contacts no other host. The page says so in a visible notice, and the real
support address is shown above the form.

To make it send for real, replace the body of `deliver()` in
`assets/js/contact.js` with a request to your endpoint that returns a promise.
Nothing else in the file changes. **Then also update:**

1. The notice above the form and the note inside the success panel in
   `contact/index.html`.
2. Section 6 of `privacy-policy/index.html`, which currently states that the
   site makes no outbound requests and that the form transmits nothing.

## Still to fill in before launch

Placeholders are rendered in a dashed red box (`.fill-in`) so they cannot be
missed. Search for `fill-in` across the HTML.

- `STATE OF REGISTRATION` — the state Coeri Dental, PLLC is registered in
  (`terms/`, `privacy-policy/`).
- `REGISTERED ADDRESS` — the publisher's address (`terms/`, `privacy-policy/`).
- `COUNTY AND STATE` — the venue for the jurisdiction clause (`terms/`).
- `support@captaincooksthegame.com` needs real mail routing at the domain, or
  the address in the legal pages is unreachable.
- Store badges in `index.html` are non-clickable "Coming soon" placeholders.
  When the listings go live, wrap each `.store-badge` in an `<a href>` and change
  the label text.

## Conventions

The site follows the game's own rules, and they are checked in review:

- **Palette** mirrors `src/palette.gd` exactly. Gold always carries
  `--gold-shadow` beneath and `--gold-light` above; green is the single forward
  action per section; red is peril imagery only; blue is navigation; purple is
  rarity.
- **Fonts are self-hosted** (Lilita One, Nunito, both OFL). No CDN, no Google
  Fonts — a third-party font request would falsify the privacy policy.
- **Banned words.** `CLAUDE.md` bans a list of real-money terms on every
  player-facing surface, and this site is one. The only sanctioned use is the
  disclaimer sentence in the footer. Check before publishing copy:

  ```bash
  grep -rniE "cash ?out|withdraw|deposit|payout|redeem|prize|crypto|wager|real money|jackpot" website --include=*.html
  ```

  Expect hits only on the footer disclaimer line.
- **Coins** render with the coin sprite and thousands separators (`12,500`),
  never a currency symbol.
