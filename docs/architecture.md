# Architecture

> One-pager. Companion to [05-verge-spec.md](05-verge-spec.md) (the detailed spec).

```
┌─────────────────────────────────────────────────────────────────┐
│  iPhone (iOS 26)                                                │
│                                                                 │
│   camera + LiDAR ─┐                                             │
│                   ▼                                             │
│            ┌──────────────────┐    ┌──────────────────┐         │
│            │ ARSession        │    │ FoundationModels │         │
│            │ (sole consumer)  │    │ LanguageModel    │         │
│            └────────┬─────────┘    │ Session          │         │
│                     │              └────────▲─────────┘         │
│         SensingKit  │                       │ VisionKit         │
│         @SensorActor│                       │ @VisionActor      │
│                     ▼                       │                   │
│            ┌──────────────────┐    ┌────────┴─────────┐         │
│            │ Fast safety loop │    │ Slow narration   │         │
│            │  • depth scan    │    │ loop             │         │
│            │  • mesh classify │    │ • @Generable     │         │
│            │  • 60 Hz         │    │ • tools          │         │
│            │  • HazardEvent   │    │ • SceneDescription│        │
│            └────────┬─────────┘    └────────┬─────────┘         │
│                     │                       │                   │
│                     └───────┬───────────────┘                   │
│                             │                                   │
│                             ▼                                   │
│                  ┌─────────────────────┐                        │
│                  │  HonestyKit         │                        │
│                  │  HonestyScorer      │                        │
│                  │  speak vs abstain   │                        │
│                  └────────┬────────────┘                        │
│                           │                                     │
│                           ▼                                     │
│                  ┌─────────────────────┐                        │
│                  │  OutputDispatcher   │                        │
│                  ├─────────────────────┤                        │
│                  │ AVSpeechSynthesizer │                        │
│                  │ PHASE + AirPods     │                        │
│                  │ CoreHaptics         │                        │
│                  └────────┬────────────┘                        │
│                           │                                     │
└───────────────────────────┼─────────────────────────────────────┘
                            ▼
                  ┌─────────────────────┐
                  │     AirPods         │
                  └─────────────────────┘
```

## Module dependency graph

```
                ┌────────────┐
                │ VergeCore  │    pure types, no Apple imports
                └─────┬──────┘
       ┌──────────────┼──────────────┬──────────────┐
       ▼              ▼              ▼              ▼
   SensingKit     VisionKit      HonestyKit      OutputKit
   (ARKit)     (FoundationModels)  (logic)      (PHASE/AV/Haptics)
       │              │              │              │
       └──────────────┴──────┬───────┴──────────────┘
                             ▼
                         ┌────────┐
                         │  App   │   SwiftUI + AppDependencies
                         └────────┘
```

All Apple-framework imports are confined to one of the four kits. `HonestyKit` and `VergeCore` import only Foundation — that's how the unit tests can run without a simulator.

## Concurrency model

- Swift 6.2 strict concurrency.
- `DefaultIsolation = MainActor` for the app target. UI code is on main by default.
- `@SensorActor` for the ARKit pipeline. ARFrames are copied to `SensorFrame` (which is `@unchecked Sendable`) inside the delegate callback before yielding.
- `@VisionActor` for the FoundationModels pipeline. Vision calls are allowed to be slow and to fail; they never block the sensor or output paths.
- `AsyncStream` joins the actors: `frames()` and `hazards()` produce streams that `WalkingViewModel` consumes from MainActor.
