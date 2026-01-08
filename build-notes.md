# Verge — Build Notes

> The stack, in one page. Companion to [README.md](README.md), [user-needs.md](user-needs.md), and the detailed spec in [docs/05-verge-spec.md](docs/05-verge-spec.md).

---

## Target

- **Platform**: iPhone, iOS 26.0+. iPhone 15 Pro or newer (LiDAR + Apple Intelligence floor).
- **Reference device**: iPhone 17 Pro (A19 Pro, 16-core Neural Engine, higher-res LiDAR, vapor-chamber thermals).
- **Language**: Swift 6.2, strict concurrency.
- **UI**: SwiftUI, `@Observable`, vanilla Apple stack (no TCA, no Combine).

---

## Frameworks

| What | Framework | What we use it for |
|---|---|---|
| Depth + world sensing | ARKit + LiDAR | `ARWorldTrackingConfiguration` with `.sceneDepth` + `.smoothedSceneDepth` + `.meshWithClassification`. Real metric distance + classified mesh anchors. |
| Scene understanding | FoundationModels (Apple Intelligence) | `LanguageModelSession` with `@Generable SceneDescription`, tools (`LocateNearestCrosswalkTool`, `CheckTrafficSignalTool`, `HonestyAuditTool`, `OCRTool`, `BarcodeReaderTool`). Image input via WWDC 2026 `Attachment` API, gated `@available(iOS 26.4, *)`. |
| Honesty layer | Pure Swift in `HonestyKit` | `HonestyScorer` fuses depth and narration, decides speak vs abstain. The differentiator. |
| Speech | AVSpeechSynthesizer | Voice selected by `.identifier`, persisted in `@AppStorage`. |
| Spatial audio | PHASE | Binaural cues; listener transform composed from `ARCamera` + `CMHeadphoneMotionManager`. |
| Haptics | Core Haptics | One cached `CHHapticPattern` per cue archetype. AHAP files in the bundle. |
| Audio session | `AVAudioSession` | `.playback` + `.spokenAudio` + `.longFormAudio`. |

---

## Architecture in one diagram

```
camera + LiDAR
       │
       ▼
  ARSession ────► fast loop (60 Hz, SensorActor) ──► HazardEvent ─┐
       │                                                          ▼
       └────────► slow loop (1–4 Hz, VisionActor) ──► SceneDesc ─► HonestyScorer
                                                                   │
                                                                   ▼
                                                         OutputDispatcher
                                                         (speech + spatial + haptics)
```

The fast loop never blocks on the slow loop. Hazard warnings tap the user via Core Haptics in ~10 ms regardless of what the language model is doing.

Full spec: [docs/05-verge-spec.md](docs/05-verge-spec.md).

---

## Module layout

Local SPM package at `Packages/Package.swift` with five library targets:

- `VergeCore` — pure types: `Bearing`, `HazardEvent`, `SceneDescription`, `Guidance`, `AbstentionPolicy`. No Apple framework imports.
- `SensingKit` — ARKit pipeline on `@SensorActor`.
- `VisionKit` — FoundationModels pipeline on `@VisionActor`.
- `HonestyKit` — fusion + abstention. Pure logic, unit-tested.
- `OutputKit` — PHASE, AVSpeechSynthesizer, Core Haptics.

Dependencies flow strictly inward toward `VergeCore`. The app target depends on all four kits and wires them together in `AppDependencies`.

---

## Build + test

- `xcodebuild -project Verge.xcodeproj -scheme Verge -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.5' build`
- `cd Packages && swift test --parallel` — runs `HonestyKitTests` and `VergeCoreTests` (the kits with no Apple-platform dependencies).
- Lint: `swiftformat .` and `swiftlint --strict` via the official Docker image.
- CI: `.github/workflows/ios.yml` runs SPM tests + Xcode build on `macos-26` runners and lint on `ubuntu-latest`.

---

## Bundled assets

- `Verge/Assets.xcassets` — app icon, accent color, launch background.
- `Verge/Resources/Haptics/*.ahap` — haptic vocabulary patterns. Designer-iterable without a rebuild.
- `Verge/Resources/Recordings/` — captured walking sessions for DebugRecorder replay. Not committed (binary, large); README in the folder explains the capture flow.

---

_Stack overview only. The "why" for these choices lives in [docs/dev-log.md](docs/dev-log.md)._
