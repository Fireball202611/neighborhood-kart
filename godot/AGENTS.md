# AGENTS.md — Neighborhood Kart (Shared Studio Rules)

Loaded by **Copilot**, **Antigravity**, **OpenCode**, and **Cline**.

## Engine & Architecture
- **Godot 4.8** (`gl_compatibility` renderer for Web PWA; Metal/Mobile later for native iOS).
- **1:1 Real-World Scale:** `1 mi = 3 laps`, `2 mi = 2 laps`, `3 mi = 1 lap`. All roads inside the fetched bbox stay drivable; glowing blue ribbon + checkpoints guide the suggested loop.
- **Map-Diorama Palette:** Matte cream ground `#F2EFE9`, sage parks `#CBE5B8`, sky water `#A5D3F0`, white roads `#FFFFFF`, coral checkpoints `#FF5A36`, cobalt loop ribbon `#2563EB`.

## Privacy & Open API Rules (Strict)
1. **NEVER commit real street addresses, lat/lon coordinates, API keys, or `.p12`/`.mobileprovision` signing files.**
2. **Nominatim:** Max `1 req/sec`, custom `User-Agent`, **no autocomplete**, cache locally in `user://`.
3. **Attribution:** Always display `© OpenStreetMap contributors` and `Open-Meteo (CC BY 4.0)`.
4. **Share via Text:** Share links/text include only `#nk=<dist>|<mode>|<time>|<routeCode>` — never street addresses.

## Asset & Import Rules
- Prefer **clean uncompressed glTF 2.0 / GLB** (no Draco/Meshopt for Godot core import).
- **OpenGL (`NormalGL`)** normal maps only; 1K–2K max textures for iPhone (`ORMMaterial3D` channel-packed).
- Log every external asset in [`ASSET_LICENSES.md`](ASSET_LICENSES.md) **before** merging.
