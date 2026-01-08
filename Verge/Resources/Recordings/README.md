# Recordings

Captured walking sessions used by the DebugRecorder replay path live here. They are intentionally not committed to git (see `.gitignore`).

## What lives here

- `*.mov` — short camera clips captured via `DebugRecorder`.
- `*.depth` — paired `Float32` LiDAR depth maps at 256×192, one per frame, with the frame timestamp embedded in the filename.

## How to capture

On a real iPhone Pro, open Settings → Debug → Recorder → "Start capture". Walk a route; tap stop. The session writes paired `.mov` and `.depth` files to the app's Documents directory. Pull them with Xcode (Devices → Verge → Container) and drop the chosen ones into a subfolder of `Verge/Resources/Recordings/` named after the route ("downtown-curbs", "campus-stairs"). The Replay tool picks them up automatically.

## Why not committed

Each pair is ~30 MB per minute walked. Even a small fixture set blows past GitHub's soft limit. We share the route metadata (intended hazards, expected abstention moments) and let testers re-capture locally.
