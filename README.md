# SUPERBIKE LEGENDS

Android-first 3D superbike racing project built with **Godot 4.4.1**.

## Current playable foundation

- Interactive 3D garage with three original fictional superbike variants.
- Procedural oval race circuit with trackside barriers, grandstands and lighting.
- Mobile touch controls plus keyboard controls for desktop testing.
- Chase and first-person camera modes.
- Arcade-style acceleration, braking, steering lean and wheel rotation.
- Three-lap race, sequential checkpoints, lap timing and results panel.
- Two moving AI rivals with lap tracking and finish-position calculation.
- Bike selection is saved locally between garage and circuit.
- GL Compatibility renderer and landscape orientation for Android.

## Android APK

A GitHub Actions workflow is configured to export a **debug APK**:

1. Open the repository's Actions tab.
2. Select **Android APK**.
3. Choose **Run workflow** (or use the APK artifact produced by a matching push).
4. Download the artifact named \`SuperbikeLegends-Android-debug\`.

The workflow is an export pipeline, not proof of device compatibility. Install and test the APK on a physical Android device before treating the build as verified. A release-signed Play Store APK/AAB is not configured yet.

## Open in Godot

1. Install Godot 4.4.1.
2. Import this repository folder by selecting \`project.godot\`.
3. Press F5 to run the project.

## Current limitations

- Bike models and track scenery are procedural blockout assets, not final Blender-quality production assets.
- Riding uses arcade-style scripted movement, not a full motorcycle rigid-body simulation.
- AI rivals follow scripted oval paths; they do not yet make tactical decisions or collide realistically.
- Bike variants currently differ in handling parameters and paint, not unique licensed manufacturer models.
- Engine audio, advanced customization, unlock progression, additional tracks, and release signing remain future work.
- Performance and touch layout still require testing on the target Android device.

## Performance and branding

The project uses Godot's GL Compatibility renderer as a mobile-oriented baseline. More advanced effects should be enabled only after profiling on the target device.

Motorcycle designs are fictional originals. Real manufacturer names, logos, sounds, and proprietary 3D models require appropriate permissions.
