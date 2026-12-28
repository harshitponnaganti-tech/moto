# Stage 2 — Visual Upgrade Asset Pipeline

This document is the production-asset contract for SUPERBIKE LEGENDS. The current project uses procedural placeholder geometry. Stage 2 must replace those placeholders with licensed, optimized 3D assets; adding more primitive meshes is not considered a visual upgrade.

## Target runtime

- Godot 4.4.1, GL Compatibility renderer, Android landscape.
- Target baseline: stable 30 FPS on mid-range Android; avoid effects that require Forward+.
- Keep a low/medium/high quality path where practical.
- Use real scale (meters), applied transforms, sensible origins, and collision meshes separated from render meshes.
- Keep source assets and license/attribution records in the repository.

## Asset directory contract

Create these folders as assets are approved:

- `assets/bikes/source/` — original source files (Blender .blend or permitted source format).
- `assets/bikes/export/` — optimized .glb files imported by Godot.
- `assets/environments/garage/` — garage meshes, materials, and textures.
- `assets/environments/track/` — trackside structures and environment props.
- `assets/materials/` — reusable material resources.
- `assets/textures/` — texture maps.
- `assets/licenses/ASSET_CREDITS.md` — asset name, author, source URL, license, modifications, and attribution text.

Do not commit an asset until its license permits redistribution in this public repository and the game. Do not use ripped game assets or assume a model is free because it is downloadable.

## Bike model acceptance checklist

Each bike must be a clearly recognizable, complete sportbike silhouette, not a stack of boxes/spheres:

- Sculpted front and rear fairings, fuel tank, tail, seat, windscreen, mirrors, clip-ons and foot pegs.
- Separate front/rear tires, rims, hubs, brake discs, calipers, forks, swingarm, chain, exhaust and lights.
- PBR base-color, normal and packed metallic/roughness maps where the source supports them.
- Sensible material separation so paint, rubber, glass, carbon and metal can be customized independently.
- Named nodes: `BikeRoot`, `FrontWheel`, `RearWheel`, `FrontFork`, `Handlebar`, `Headlight`, `TailLight`.
- Origin at ground contact midpoint; forward axis consistent with the current project (+/- Z must be checked on import).
- LOD or reduced-detail variant for mobile; target a practical mobile triangle budget and texture sizes.

## Garage acceptance checklist

- Replace the primitive showroom with a designed premium garage: floor, walls, ceiling, light fixtures, display platform, branded-but-fictional signage and restrained props.
- Use baked/static lighting or inexpensive real-time lights where possible.
- Add a slow presentation camera orbit and a dedicated bike turntable.
- Keep UI readable and ensure camera/UI work at 16:9 mobile landscape.

## Track acceptance checklist

- Replace repeated box road segments with a continuous road mesh with proper banking/curbs where practical.
- Add asphalt material with subtle roughness/normal detail, painted track markings, kerbs, runoff, barriers, pit buildings, stands and distant environment.
- Use instancing/multimesh for repeated props; avoid hundreds of unique draw calls.
- Use a mobile-friendly sky/environment and a restrained post-processing budget.

## Integration and verification

1. Import optimized GLB assets into Godot and confirm scale, orientation, materials and node names.
2. Replace the garage and track placeholders without breaking existing scene navigation, bike selection, race controls, lap logic or APK workflow.
3. Add fallback placeholder assets only where required so the project remains runnable.
4. Run the Godot headless import/check workflow and Android export workflow.
5. Test the APK on a physical Android device; record device, resolution, average FPS, load time and any visual issues.
6. Do not mark an item complete based only on a successful export. Include screenshots or a short capture from the actual game.

## Current honest status

The current main branch contains procedural placeholder bikes and environment geometry. No production-quality external model or texture pack has been integrated yet. This branch establishes the asset and integration requirements; it is not itself the finished visual upgrade.
