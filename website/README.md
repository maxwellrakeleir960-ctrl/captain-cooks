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

## Do not delete `.gdignore`

This folder sits inside the Godot project, so without the empty `.gdignore`
file the editor imports every image and font here as a game resource and the
exporter packs them into the APK and IPA — roughly 2 MB of website art shipped
inside the game for no reason. `.gdignore` makes Godot skip the directory
entirely.

If you ever see `*.import` files appear under `website/`, `.gdignore` has gone
missing. Restore it and delete them.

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

## Caching — read this before you change any CSS or JS

**Every CSS and JS reference carries a `?v=` stamp.** When you edit
`assets/css/site.css` or anything in `assets/js/`, **bump that number in all six
HTML files** or returning visitors get new markup with old rules — which renders
as a broken page, not a slightly stale one.

The site is currently on `?v=3`. To bump it, replace both numbers below:

```bash
cd website && grep -rl '?v=3' . --include=*.html | xargs sed -i 's/?v=3/?v=4/g'
```

`_headers` sets the policy for Netlify and Cloudflare Pages: HTML always
revalidates, versioned assets cache hard. On nginx the equivalent is:

```nginx
location ~* \.html$            { add_header Cache-Control "no-cache"; }
location ~* ^/assets/(css|js)/ { add_header Cache-Control "public, max-age=31536000"; }
```

Note that `python -m http.server` sets **no** cache headers at all, so browsers
cache heuristically and may not revalidate. If a local change does not appear,
that is why — hard-reload (Ctrl+Shift+R) rather than assuming the change failed.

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

**`assets/js/contact.js` sends nothing.** It validates in the browser and then
shows a "Message successfully sent" panel; there is no fetch, no XHR and no form
action anywhere in it. This is what lets the privacy policy state truthfully that
the site contacts no other host.

> **The page does not tell visitors this.** By the publisher's decision the
> visible "this is a demonstration" notices were removed, so anyone using the
> form believes their message was delivered. The real support address is shown
> above the form, so nobody's only route is the dead one — but until `deliver()`
> is wired up, **support messages sent through the form are lost.**

To make it send for real, replace the body of `deliver()` with a request to your
endpoint that returns a promise. Nothing else in the file changes. **Then also
update section 6 of `privacy-policy/index.html`**, which currently states the
site makes no outbound requests.

## Publisher details

The legal pages name **Coeri Dental, PLLC, United States** as publisher, with no
street address and no state, by the publisher's own decision. The support
address `support@captaincooksthegame.com` is live and is the only contact route
given.

Two consequences worth knowing, neither of which blocks a store submission:

- The governing-law clause in `terms/` names only "the United States". US
  contract law is state law, so a court asked to enforce it has to select a state
  regardless, and the venue clause names no forum. Naming the state later is a
  one-line edit in section 15 of `terms/index.html` and section 1 of both legal
  pages.
- Some jurisdictions expect a postal address for a trader in consumer-facing
  terms. If that is ever raised, it goes in the same two places.

A `.fill-in` CSS class exists for marking anything still to be supplied — it
renders as a dashed red box so it cannot be missed in review. Nothing currently
uses it.

## Still to do before launch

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
