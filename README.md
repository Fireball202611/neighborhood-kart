# Neighborhood Kart

**Real-street map-diorama kart racer** built around any address using OpenStreetMap (Nominatim + Overpass), Open-Meteo elevation & live weather, and USGS 3DEP.

- **1 / 2 / 3 mile loops** (`1 mi = 3 laps`, `2 mi = 2 laps`, `3 mi = 1 lap`)
- **All roads drivable** — cobalt glowing ribbon + coral checkpoints guide the loop; shortcuts & detours stay open
- **Two modes:** Street Race (rivals, traffic, Coffee Shot / Cone / Green Wave items) & Pure Time Trial (ghost replay)
- **Privacy-first:** Your street address stays strictly in your own device's `localStorage` — never stored on a server or leaked in text-share links

## Play & Share
- **Web PWA:** [`web-deploy/`](./web-deploy/) — deployed automatically to GitHub Pages via [`.github/workflows/deploy-pages.yml`](./.github/workflows/deploy-pages.yml)
- **Standalone Prototype:** [`neighborhood-kart.html`](./neighborhood-kart.html)
- **Godot 4.8 Project Scaffold:** [`godot/`](./godot/)
- **Game Design Doc:** [`GDD.md`](./GDD.md)

## Attribution
Map data `© OpenStreetMap contributors` (ODbL 1.0) · Elevation & weather by Open-Meteo (CC BY 4.0) · US terrain reference USGS 3DEP (Public Domain).
