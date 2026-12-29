# Dustline Mobile FPS (Godot 4.3)
Original offline tactical FPS in an industrial depot, targeting Android arm64-v8a (Pixel 6a class). No imported meshes, textures, or audio.

## Build from a phone
Open the repository's Actions tab, select **Godot Android APK**, then open the successful run and download the **Dustline-FPS-Android-APK** artifact. Extract the APK and install it on Android. GitHub generates the debug key on first build and caches it; if the signing key changes after cache eviction, Android may require uninstalling the previous test build.
Tagged builds (`dustline-v*`) additionally upload the APK to Releases.

## Controls
- Left touch: movement, analog joystick.
- Right touch: turn camera; hold FIRE and drag to fire while looking.
- AIM: hold to zoom; JUMP / Crouch / Reload / Swap.
- Desktop debug: WASD + mouse, left click fire, right click aim, R reload, C crouch, Space jump, 1/2/3 switch weapon.

## Implementation
- Mobile Vulkan renderer, ACES, MSAA 4x, 100% 3D render scale, ETC2/ASTC enabled.
- Original geometry, chamfered ArrayMesh weapon components, procedural PBR noise materials, reflection probe, static mesh batching.
- Bot navigation mesh baked from colliders at startup, hearing, visibility rays, cover selection, bursts, anatomical damage areas, deathmatch respawn.
- Procedural AudioStreamGenerator effects and animated composite first-person model.
- CI imports the project, fails on script parse errors, and runs an automated smoke test before exporting.

This is an iterative indie-game prototype, not a reproduction of an existing shooter or AAA-quality asset pack. Device frame rate and visual quality require real Android playtesting.
