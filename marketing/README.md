# Twelve Stars — Marketing & Play Store Pipeline (`twelvestars.app`)

Single source of truth unifying **`https://twelvestars.app`** and the **Google Play Store** listing (`com.mweastwood.twelve_stars`, Android + Wear OS).

## Directory Layout

- `marketing/raw_screenshots/` — Verbatim, untouched captures from Android & Wear OS (`1080×2410` phone, `426×426` watch).
- `marketing/manifest.json` — Unified copy, feature captions, Play Store listing metadata, and screenshot ordering.
- `marketing/build_marketing_assets.py` — Repeatable asset processor & web-hosting assembler.
- `marketing/dist/clean/` — Notification-trimmed, gesture-bar-free full-resolution PNGs.
- `marketing/dist/play_store/` — Upload-ready Google Play assets:
  - `phone/01_missal.png` .. `07_bible-study.png` (`1080×1920` RGB)
  - `wear/01_wear-watchface.png`, `02_wear-gospel.png` (`450×450` opaque RGB on `#000000`)
  - `feature_graphic.png` (`1024×500` RGB)
  - `en-US/title.txt`, `short_description.txt`, `full_description.txt`
- `marketing/site/` — Static `twelvestars.app` landing page (`index.html`), Privacy Policy (`privacy.html`), `robots.txt`, `sitemap.xml`, and WebP/PNG assets under `marketing-assets/`.

## Updating Screenshots or Copy

1. Drop new verbatim screenshots into `marketing/raw_screenshots/` and update `marketing/manifest.json` if adding/reordering entries or editing copy.
2. Rebuild all website + Play Store outputs:
   ```bash
   python3 marketing/build_marketing_assets.py
   ```
3. Verify with the test suite:
   ```bash
   python3 -m unittest discover marketing
   ```

## How `twelvestars.app` Serves Both Marketing & the Flutter Web App

Both `.github/workflows/deploy_prod.yml` and `.github/workflows/deploy_dev.yml` run:

```bash
python3 ../marketing/build_marketing_assets.py --assemble-web build/web
```

right after `flutter build web`. That step moves Flutter's SPA entrypoint from `index.html` to `app.html` and copies `marketing/site/` into `app/build/web/`. Combined with `app/firebase.json` (`"cleanUrls": true`, `"trailingSlash": false`, and rewrite `** -> /app.html`):

- `https://twelvestars.app/` → instant static marketing landing page (`index.html`)
- `https://twelvestars.app/privacy` → static Privacy Policy (`privacy.html`, HTTP 200 without redirect)
- `https://twelvestars.app/missal`, `/bible/...`, `/library/...`, `/prayers`, `/prayers/rosary`, `/search`, `/saints`, `/notes`, `/settings` → rewritten to `/app.html` (Flutter Web App at root paths with zero `--base-href` changes)

## Connecting `twelvestars.app` in Firebase Console (One-Time DNS Setup)

1. Open **Firebase Console → `twelve-stars-prod` → Hosting → Add custom domain**.
2. Enter **`twelvestars.app`** (and optionally add **`www.twelvestars.app`** set to redirect to `twelvestars.app`).
3. Add the **TXT** verification record Firebase displays at your domain registrar, then add the **A** records Firebase provides for the apex domain (`twelvestars.app`).
4. Firebase automatically provisions and renews the SSL certificate (usually within 15–60 minutes after DNS propagates).
5. Push a release tag (`vX.Y.Z`) to trigger `.github/workflows/deploy_prod.yml` and publish the new bundle live to `https://twelvestars.app`.
