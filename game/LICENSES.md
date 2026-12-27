# Road Rush — Asset Licenses & Provenance

All 3D models, textures, and sound effects included in Road Rush are original procedural assets created specifically for this project and released under **CC0 1.0 Universal (Public Domain)** — free for commercial and non-commercial distribution inside published games with zero third-party brand trademarks.

| Asset Category | Files | License | Notes |
|---|---|---|---|
| Player GT Hypercar & RHD Cockpit | `game/assets/models/player_car.glb`, `cockpit.glb` | CC0 (Original) | Bespoke brand-free aerodynamic GT hypercar & RHD cockpit; no third-party brand logos or trademarks |
| Traffic Vehicles (7 classes) | `hatchback.glb`, `sedan.glb`, `auto.glb`, `van.glb`, `lorry.glb`, `tanker.glb`, `bus.glb` | CC0 (Original) | Under 3,000 triangles each; Indian highway vehicle silhouettes |
| Foliage & Scenery (15 models) | `tree_*.glb`, `bush.glb`, `bld_*.glb`, `street_lamp.glb`, `person.glb` | CC0 (Original) | Procedural Three.js GLB exports |
| Sky & PBR Textures | `sky_cloudy_2k.png`, `asphalt_*.png`, `car_shadow.png`, `motion_streaks.png`, `tree_card.png`, `vignette.png` | CC0 (Original) | Procedural 2K panoramic sky & 1K/512px PBR textures |
| Sound Effects (22 WAVs) | `game/audio/*.wav` | CC0 (Original) | Procedural DSP synthesized audio |

## AI-Generated Visual Asset Textures (v9, 2026-12-27)
- `game/assets/textures/sky_cloudy_2k.png` — Dramatic volumetric cloudy sky panorama (generated via Gemini image generation, mirror-stitched to 2048×1024 seamless equirectangular panorama)
- `game/assets/textures/tree_card.png` — Indian neem tree cutout (generated via Gemini image generation on magenta key, chroma-keyed to 512×512 RGBA alpha-scissor card)
- `game/assets/textures/bld_facade.png` — Flat Indian apartment & shop front elevation (generated via Gemini image generation, 512×512)
- `game/assets/textures/billboard_apex.png` — Invented brand motorsport poster (`APEX TYRES / VELOCE GT`, generated via Gemini image generation, 512×256)
- `assets_src/raw/supercar_concept.png` — Original brand-free concept supercar studio render (generated via Gemini image generation for optional TRELLIS.2 / Meshy image-to-3D pipeline)

## Third-Party Asset Pack (v11, 2026-12-27)
- **GIZMO 3D City Road Pack** (`gizmo_bus_stop.glb`, `gizmo_news_kiosk.glb`, `gizmo_cones.glb`, `gizmo_scooter.glb` — merged into single-mesh vertex-colored GLBs for mobile performance)
  - License: Commercial & non-commercial game use permitted (modified or as-is); raw model files not redistributed standalone.
