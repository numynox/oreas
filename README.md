# Oreas

A travel-planning map for activities stored in Airtable. Oreas shows every activity of a trip base on an interactive map, with filters, search, color coding, photos and a detail view, plus a day-by-day itinerary.

Everything it uses is free: [Svelte 5](https://svelte.dev), [Vite](https://vite.dev), [Tailwind CSS](https://tailwindcss.com), [MapLibre GL JS](https://maplibre.org), plus map data from [OpenFreeMap](https://openfreemap.org), hillshade from [AWS Terrain Tiles](https://registry.opendata.aws/raster-public-geospatial-data/) and [GEBCO](https://www.gebco.net), and other open data.

## Features

- **Map**: markers that you can color by type, status, region, priority or access. Nearby markers simply overlap (no clustering) and shrink when zoomed out. Hover a marker for a preview with a photo.
- **Map styles**: Streets (follows the light/dark theme), Minimal, **Terrain** (hillshade and 3D relief from AWS Terrain Tiles; starts flat, tilt with right-drag or a two-finger drag), Topographic, Satellite, Railway (OSM Railway overlay) and More.
- **Filters and search**: filter chips for type, status, region, priority and access (public transport / car), collapsed by default; options without matches are dimmed and listed last. Search covers name, location and notes. Skipped and deprecated activities are hidden by default.
- **Rate mode**: the **Rate** button walks through every active activity without a rating (in a geographic tour), zooms to it and shows its details with the choices Low, Medium, High and Must have. Ratings are saved to Airtable.
- **Itinerary**: switch between **Explore** and **Itinerary** at the top of the panel (bookmarkable as `#itinerary`). The itinerary lists the trip day by day from the `Itinerary` table: date, day title, overnight city and accommodation, the travel leg (short label; the full travel details open in a popup), and the linked activities. Notes and photo spots are collapsed per day and expand on click. The overview on top (date range and all overnight stops) stays in place while the day list scrolls. Select a day by clicking it, with the overnight-stop chips, or step through the days with ↑/↓ (Esc shows the whole trip). The map then frames all of that day's activities plus last night's and tonight's stop, and draws the trip line through all overnight stops.
- **Details**: an image carousel with a fullscreen lightbox, duration, cost, booking flag, notes, the website and a Google Maps link.
- **Budget**: costs come from the `Cost (EUR)` rollup of the `Budget` table, on both activities and itinerary days. A cost is only shown when budget items are linked (an empty rollup is 0, which would otherwise read as "Free"). The itinerary shows each day's cost and the sum over all days.
- **Read-only mode and share links**: Settings takes a write token, a read-only token, or both. With only the read-only token, rating and creating columns are disabled. **Settings → Share read-only link** encrypts the base ID and the read-only token with a password (PBKDF2 + AES-GCM) into a link (`…/#share=…`). The recipient opens it, enters the password, and Oreas stores the token in their browser, syncs and opens the map. The fragment is never sent to the server. To revoke access, delete the read-only token in Airtable. Recipients must be able to reach the address the link was created on.
- **Unplaced activities**: records without Latitude/Longitude still appear in the list with an "Unplaced" badge.
- **Offline-friendly cache**: data is stored in `localStorage`. It syncs automatically when the cache is more than 24 h old, or when you press sync.
- **Offline images**: after each sync, the large thumbnail of every image is saved to IndexedDB in the background. Full-size images are saved when you first open them in the fullscreen viewer, or when you download them in Settings.
- **Offline app and map**: a service worker (production build only) caches the app itself, so Oreas starts without a connection. Every map area you look at is cached as you go. **Settings → Download map** lets you select and download a region in advance.
- **Installable**: a web app manifest lets you add Oreas to the home screen or install it as an app (Chrome, Edge, Safari, Firefox on Android). Downloads ask the browser to make storage persistent.
- **Robust to column renames**: columns are referenced by Airtable field ID, so renaming a column changes nothing. If a column is deleted, Oreas asks you to pick a replacement in **Settings → Field mapping**. There, **Create missing tables and columns** creates any missing table (with all its columns) or the columns left on *Select a column…* in an existing table; choose *— none —* for columns you don't want.
- Light and dark themes, plus a mobile bottom-sheet layout.

## Airtable token

Create [personal access tokens](https://airtable.com/create/tokens), each limited to your trip base. One of them is enough:

- **Write token**: scopes `data.records:read`, `schema.bases:read`, `data.records:write` (ratings) and `schema.bases:write` (**Create missing tables and columns**)
- **Read-only token**: scopes `data.records:read` and `schema.bases:read`. Needed for share links; on its own it makes Oreas read-only.

The base needs a table named `Activities` with at least a name column and `Latitude`/`Longitude` number columns. All other columns are optional and can be mapped in the app. Both tables (`Activities` and `Itinerary`) are found by these default names on the first sync and then remembered by ID, so renaming them is fine; if yours are named differently, pick them in **Settings → Field mapping**.

The optional `Itinerary` table has one row per day: `Date` (required), `Day Title`, `Overnight city`, `Accommodation`, `Travel` (short label), `Travel details` (shown in a popup), `Activities` (links to the activity table), `Notes`, `Cost (EUR)` and `Budget` (links to the `Budget` table), `Photo spots`, and `Overnight Latitude` / `Overnight Longitude` (place the stop on the map and draw the trip line).

## Deployment options

The API key is never shipped in the JavaScript bundle.

| | Where the key lives | How the browser reaches Airtable |
|---|---|---|
| Local dev | `.env` (git-ignored) | Vite dev proxy `/api/airtable` adds the key on the server |
| Docker (Raspberry Pi, Vesta) | Stack environment / `.env` / Vesta settings | nginx proxy `/api/airtable` (GET, single-record PATCH, creating tables/fields) adds the key on the server |
| GitHub Pages | Entered in **Settings** (or opened from a share link) and kept in that browser's `localStorage` | Directly to `api.airtable.com` |

In proxy mode the server provides a public `/config.json` containing the base ID, but never the key. If that file is missing, as on GitHub Pages or in a container without a key, the app switches to direct mode. Tokens entered in Settings (or from a share link) take precedence over the proxy.

### 1. Local

```bash
cp .env.example .env   # then fill in AIRTABLE_API_KEY and AIRTABLE_BASE_ID
npm install
npm run dev            # http://localhost:5173
```

### 2. Raspberry Pi with Docker Compose / Dockhand

`docker-compose.yml` builds the image on the Pi itself. It is a multi-stage build that uses Node to build the app and nginx to serve it, and it works on arm64.

**Dockhand ("stack from Git")**: point the stack at this repository and the `docker-compose.yml` at its root. Then set these stack environment variables:

```
AIRTABLE_API_KEY=pat_...your_token...
AIRTABLE_BASE_ID=app...your_base_id...
OREAS_PORT=8080                      # optional host port
```

All of them are optional. Without `AIRTABLE_API_KEY` there is no proxy, and each user enters a token in Settings, as on GitHub Pages.

**Plain Docker Compose**:

```bash
cp .env.example .env   # fill in the key and base ID
docker compose up -d --build
```

The app is served at `http://<pi>:8080`. The proxy accepts only `GET` requests, `PATCH` of a single record (ratings) and `POST` to create tables or fields (field mapping), and the key exists only in the container's nginx config, never in the web bundle. It checks Airtable's certificate and refuses requests from other websites (browsers mark these only over `https` or on `localhost`).

There is no sign-in: with a key, everyone who can open the address can read and change what the token allows. Keep it in your home network, and limit the token to the one base.

Offline start, installing the app and share links need `https` (or `localhost`).

### 3. Vesta

[Vesta](https://github.com/numynox/vesta) builds the app from this repository and serves it with `https`, at home and over VPN:

1. **Apps → Add app → From GitHub** with the address of this repository, as a **private** app. Never make it public while it has a key.
2. Enter `AIRTABLE_API_KEY=…` and `AIRTABLE_BASE_ID=…` under **Settings**, file `server/oreas.env`. Vesta restarts the app with them.

The app keeps no data on the server, so Vesta has nothing to back up but these settings. The trip itself is only in Airtable.

### 4. GitHub Pages

The workflow `.github/workflows/pages.yml` builds and deploys the app. It runs on every push to `main`, or by hand (**Actions → Deploy to GitHub Pages → Run workflow**). Create share links there, not at a private address: a link contains the address it was created on.

## Development

```bash
npm run check   # svelte-check / TypeScript
npm run build   # static build into dist/
```

Project layout:

```
src/
  App.svelte                 layout (desktop panels / mobile sheet)
  lib/state.svelte.ts        app state (Svelte 5 runes): data, filters, sync, cache
  lib/airtable/
    config.ts                proxy vs direct mode, local settings
    client.ts                Airtable REST + Meta API (records keyed by field ID)
    fields.ts                rename-safe field mapping
    activities.ts            record → Activity conversion, formatting
    itinerary.ts             record → Day conversion, stays, date helpers
    cache.ts                 localStorage cache (24 h)
  lib/share.ts               encrypted read-only share links
  lib/images.svelte.ts       offline image store (IndexedDB blobs → object URLs)
  lib/offlineMap.svelte.ts   offline map: tile plan for the activity area, bulk download, storage persistence
  service-worker.js          service worker template (app shell + map tile caching), built into dist/sw.js
  lib/mapStyles.ts           basemap catalog (vector styles, raster maps, hillshade/rail overlays)
  lib/basemap.ts             style/overlay helpers for the map
  lib/components/            Map, filters, list, detail drawer, settings, mapping, lightbox…
public/                      favicon, app icons, web app manifest
docker/                      nginx proxy template + runtime config.json script
```

Note: Airtable image links expire after about 2 h. Stored images are keyed by their stable attachment ID, so they keep working. If an image that was never stored fails to load in an older cache, the app shows a placeholder and suggests re-syncing.
