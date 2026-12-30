# Neighborhood Kart — Game Design Document & Studio Spec

> **Official Title:** **Neighborhood Kart** · **Owner Brief Locked:** Dec 30, 2026 · **Producer:** Boss  
> **First Deliverable:** Shareable self-contained HTML5 prototype (`neighborhood-kart.html`) → Godot 4.8 Web/HTML5 PWA → native iOS `.ipa` via CI  
> **Privacy Rule:** Owner's address stays **strictly local on-device** (never committed to git, never leaked into text-share links).

---

## 1. High Concept

**"Like Mario Kart, but your own city."** Enter any street address, pick a **1, 2, or 3 mile** loop, and race across a clean **minimalist map-diorama** version of your real neighborhood — real street layouts, real hills and elevation changes, real landmarks, and **live weather + time-of-day** synced to your location. **Every road in the map area is drivable** — race checkpoints and glowing arrows guide the suggested loop while leaving every side street open for shortcuts or detours.

---

## 2. Locked Owner Decisions

| Pillar | Locked Decision |
|---|---|
| **Visual Style** | **Clean minimalist map-diorama** — Google/Apple Maps brought to life (matte cream/sage/slate palette, soft extruded buildings, subtle shadows, crisp lane markings, bold floating route ribbon & street pins). Silky 60fps on iPhone. |
| **Course Distances & Laps** | **1:1 real-world distance, smart laps:** **1 mi = 3 laps** · **2 mi = 2 laps** · **3 mi = 1 long loop** |
| **Road Rules** | **Checkpoints + glowing route arrows** mark the loop; **all fetched roads stay drivable** (shortcuts, detours, and free-exploring always allowed). |
| **Controls (iPhone)** | **Landscape**, **auto-accelerate** + **thumb steering**, **drift** button, and **item** button (hidden in Pure Time Trial). |
| **Privacy** | Entered address stays **strictly local on-device** — sent only to geocoding/map/elevation/weather APIs; never committed to git or bundled in shared builds. |

### Gameplay Differentiators (Two Modes on One Engine)

To satisfy both arcade mayhem *and* pure skill racing without cluttering either experience:

1. **Street Race Mode:**
   - Arcade **drift-boost** (charge spark tiers around corners, release for speed surge).
   - **Local landmark / neighborhood items** (no generic shells) — e.g., *Coffee Shot* (instant espresso turbo), *Construction Cone* (drop blocker), *Green Wave* (turns nearby hazards/traffic away + brief boost), *Pothole Patch* / *Crosswalk Shield*. Spawned near real POIs/intersections (cafés, parks, schools).
   - **NPC city traffic & road hazards** (low-poly buses, compact cars, construction cones) following OSM road lanes.
2. **Pure Time Trial Mode:**
   - **No items, no traffic** — pure drift/line skill racing.
   - **Time-trial ghosts** + per-loop local leaderboards (shareable seed/route hash without exposing home address).

**Shared in Both Modes:** **Live weather & time-of-day** (clear, rain/wet-road grip shift, fog, dusk/night street glow) synced from Open-Meteo to the city's actual clock & forecast.

---

## 3. Open APIs, Attribution & Rate-Limit Rules

| Data Need | Primary Open API | Limits / Usage Policy (Verified Dec 2026) | License / Attribution |
|---|---|---|---|
| **Address → Lat/Lon** | **OpenStreetMap Nominatim** (`https://nominatim.openstreetmap.org/search`) | **Max 1 req/sec total per app**, custom `User-Agent` required, **NO autocomplete on keystrokes**, cache results. Review [Nominatim Usage Policy](https://operations.osmfoundation.org/policies/nominatim/). *(For public commercial scale: self-host Nominatim/Photon or swap to Geoapify/LocationIQ/Stadia.)* | **ODbL 1.0** — display `© OpenStreetMap contributors` |
| **Roads, Buildings, Parks, Water, POIs** | **Overpass API** (`https://overpass-api.de/api/interpreter`) | One-off/light dev only on public server (~100 queries/day for regular apps); single bounding-box query fetched **once per address** and cached locally as JSON/mesh cache. | **ODbL 1.0** — `© OpenStreetMap contributors` |
| **Elevation (Fast Grid / Global)** | **Open-Meteo Elevation API** (`https://api.open-meteo.com/v1/elevation`) | **Copernicus GLO-90 (90m)** worldwide, batch up to **100 coords/request**. **Free for non-commercial only** (commercial requires paid `customer-api.open-meteo.com` key). | **CC BY 4.0** — credit Open-Meteo |
| **Elevation (High-Res US Hills)** | **USGS 3DEP EPQS** (`https://epqs.nationalmap.gov/v1/`) | US-only (meters/feet, interpolated from 3DEP DEM); point queries, **pace gently** (no flooding). Optional refinement pass along the chosen race loop polyline! | **Public Domain** (US Gov) — credit USGS 3DEP |
| **Live Weather & Sun** | **Open-Meteo Forecast API** (`https://api.open-meteo.com/v1/forecast`) | `current=weather_code,temperature_2m,precipitation,is_day,cloud_cover` (non-commercial free; commercial requires key). | **CC BY 4.0** — credit Open-Meteo |

> **Boss Legal Gate:** If we ever monetize/sell on the App Store, swap public Nominatim + free Open-Meteo tier to a commercial-friendly provider or self-hosted instance before launch.

---

## 4. Technical Architecture (Real-Street Loop Generator)

```text
[User enters address + picks 1 / 2 / 3 mi]
        │
        ▼  (1) Geocode once + check local cache (never commit address)
[Nominatim] ──► (lat, lon)
        │
        ▼  (2) Single bbox Overpass query (radius: 0.75 mi / 1.1 mi / 1.5 mi + padding)
[OSM Raw Graph] ──► highway ways (drivable), building polygons, landuse=park/grass, natural=water, amenity/shop POIs
        │
        ▼  (3) Elevation sampling (grid + loop nodes)
[Open-Meteo GLO-90 batch] (+ optional [USGS 3DEP] pass on loop nodes in US)
        │
        ▼  (4) Local ENU projection (meters, origin = start point) + smoothing
[Terrain Mesh + Road Ribbon Graph]
        │
        ▼  (5) Real-Road Loop Builder (target: 1.0 mi = 1609 m | 2.0 mi = 3219 m | 3.0 mi = 4828 m)
        │      • Build undirected/directed road graph from drivable ways (exclude footway/path/steps/motorway_link unless needed)
        │      • Score simple cycles starting/ending at nearest road node to address
        │      • Criteria: |length - target| ≤ 12%, minimal backtracking/U-turns, interesting turn mix, stay inside bbox
        │      • Fallback: out-and-out connector loop across two distinct avenues if cul-de-sac neighborhood lacks clean cycle
        │
        ▼  (6) Diorama Build + Local Cache
[All Drivable Roads + Extruded Pastel Buildings + Parks/Water + Route Ribbon + Checkpoints + Landmarks + Ghost Store]
```

### Scale & Physics Notes
- **Coordinate Precision:** Project `(lat, lon)` to local East-North-Up meters relative to the start node to eliminate floating-point jitter in Godot 4.8.
- **Elevation Smoothing:** Clamp impossible DEM spikes (e.g., bridges/overpasses or 90m grid cliffs next to flat roads) with a gentle Laplacian pass along connected road vertices so karts stay planted and hills feel exhilarating, not glitchy.
- **All-Roads Drivable Rule:** Every road segment inside the bbox gets collision + matte asphalt ribbon mesh. Off-loop streets omit the glowing route ribbon and checkpoint arches, letting players freely detour or hunt alley shortcuts. A small compass arrow points back to the next missed checkpoint.

---

## 5. Map-Diorama Art Direction (Pixel's Spec)

| Element | Hex Palette (Day Default) | Material / Shader |
|---|---|---|
| **Ground Base** | `#F2EFE9` (warm map cream) | Matte unlit/toon-lambert, faint topographic contour tint |
| **Parks / Grass** | `#CBE5B8` (soft sage) | Matte flat polygon slightly raised (`+0.02 m`) |
| **Water** | `#A5D3F0` (clean sky blue) | Soft specular shimmer, gentle animated ripple |
| **Buildings** | `#FFFFFF` / `#EAE6DF` / `#DCE2EA` | Flat-shaded extruded OSM footprints (default height `6–14 m` from `building:levels` or type) + crisp subtle AO edge |
| **Secondary Roads** | `#FFFFFF` with `#D6D1C7` curb outline | Clean flat ribbon, subtle center dashes |
| **Active Loop Ribbon** | `#3B82F6` → `#2563EB` chevron glow | Animated directional strip hovering `+0.08 m` over loop asphalt |
| **Start/Finish & Checkpoints** | `#FF5A36` (coral) + `#111827` crisp ink | Minimalist floating arches & numbered pins |
| **Karts & Props** | Bold toy primaries (`#FF4D4F`, `#0EA5E9`, `#FACC15`, `#22C55E`) | Rounded low-poly Kenney/Quaternius silhouettes + soft contact blob shadows |

**Weather / Time-of-Day Shifts:**
- **Dusk / Night:** Cool indigo ground tint (`#2B3245`), warm amber glowing building windows + kart headlights.
- **Rain:** Soft slate sky tint, diagonal streak particles, slightly lower lateral grip (longer drifts!).
- **Fog:** Shortened subtle horizon fade matching diorama depth.

---

## 6. Team Sprint Assignments (First Playable Vertical Slice)

- **Dot (Godot Lead):** Project scaffold in **Godot 4.8** (Compatibility renderer for Web PWA + Metal/Mobile for native iOS later), ENU mesh builder, arcade kart physics (auto-accelerate, drift tiers, elevation slopes), checkpoint loop validation.
- **Pixel (Art Lead):** Lock diorama palette, shaders, UI pins/HUD icons, and coordinate **Kenney** / **Quaternius** low-poly karts, trees, cones, buses, and café/park landmark icons (all CC0 / verified in `ASSET_LICENSES.md`).
- **Cody (Code Lead):** Nominatim + Overpass + Open-Meteo/USGS API client modules with strict caching, rate-limit guards, privacy hygiene, `AGENTS.md`, and deterministic loop-finder unit tests (GUT / GdUnit4).
- **Porter (3D & Porting Lead):** Prep low-poly kart, bus, cone, tree, and checkpoint arch `.glb` kit (clean uncompressed GLB, unified scale, <2K tris per kart for silky iPhone 60fps).
- **Launch (iOS Lead):** Single-threaded **Godot 4.8 Web/HTML5 PWA** export config (landscape lock, safe-area inset HUD, touch controls verified in iPhone Safari) + future GitHub Actions `.ipa` CI stub.

---

## 7. Locked Launch Decisions (Dec 30, 2026)

1. **Title:** **Neighborhood Kart** (locked).
2. **First Build:** Playable, single-file **HTML5/Canvas 3D map-diorama prototype** ([`neighborhood-kart.html`](./neighborhood-kart.html)) — runs in desktop or iPhone Safari with zero install.
3. **Address Handling:** **Test on your address locally** — type it right inside the app (cached only in device `localStorage`, with one-tap **Clear Local Data**). Includes a built-in procedural fallback neighborhood if opened offline or inside a network-restricted preview.
4. **Shareable via Text:** Built-in **Share Challenge** button (`navigator.share` / SMS / clipboard) generates a clean text challenge with mode, distance, lap time, and route hash — **home address is never included** in share links by default.
