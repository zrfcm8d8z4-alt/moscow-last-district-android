# Dustline Mobile FPS (Godot 4.3)

A fully procedural, source-only first-person arena shooter prototype for Android. No downloaded meshes, textures, sounds, or other binary game assets are required.

## Build

Open this folder with Godot 4.3. Install the official Android export templates and configure the Android SDK/JDK in the editor, or run the repository workflow **Godot Android APK**. The workflow creates a debug keystore and exports an arm64 APK artifact.

## Controls

- Left lower area: virtual movement stick.
- Right half: swipe to look.
- FIRE: hold to fire while continuing to aim.
- AIM: hold for a tighter FOV.
- JUMP, crouch toggle, reload, weapon cycle.
- Desktop: mouse look; WASD movement; left mouse fire.

## Current prototype scope

- Procedural concrete/metal/wood arena, sunlight, ACES tonemapping, glow and reflection probe.
- Procedural first-person rifle viewmodel, recoil, hitscan, muzzle light, impact marks and synthesized shot audio.
- Tactical bots with patrol movement, line-of-sight checks, strafing, burst-like fire and respawn loop.
- Touch HUD with movement joystick, dynamic crosshair, health, ammunition and frag counter.

This is an original low-poly-to-mid-detail procedural prototype, not a reproduction of Counter-Strike 2's proprietary assets or fidelity. Godot's mobile renderer and Android hardware determine final performance.


CI uses the pinned Godot 4.3 image tag `barichello/godot-ci:4.3` from Docker Hub. The repository workflow is stored at `.github/workflows/build-android.yml`.
