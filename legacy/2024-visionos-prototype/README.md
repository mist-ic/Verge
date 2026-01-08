# Verge (Vision Pro prototype)

An assistive walking-guidance app for blind and low-vision people, built on Apple Vision Pro.

## Why

Vision Pro reconstructs the room continuously and classifies surfaces — floor, wall, door, window, table. That's the kind of grounded spatial information a blind person needs when walking into an unfamiliar space. The app runs in an immersive scene, tracks the geometry through ARKit, and speaks short directional cues through AirPods using spatial audio.

The interesting wedge: cross-check whatever an AI scene describer says against the mesh. If the describer says "clear ahead" while the mesh shows a chair at 0.8 m, don't repeat it — say "I'm not sure."

## Stack

Swift, visionOS 1.0. `ARKitSession` with `WorldTrackingProvider` and `SceneReconstructionProvider`. `RealityView` for the debug overlay. Spatial audio via PHASE.

## Status

Shelved July 2024. Vision Pro adoption stayed too low for an assistive app targeted at blind users to reach anyone. Picked back up January 2026 on iPhone — see the root [README](../../README.md).

## License

MIT.
