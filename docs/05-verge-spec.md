# 05 — Verge Architecture Spec

> Companion to [README.md](../README.md), [user-needs.md](../user-needs.md), [build-notes.md](../build-notes.md). This document is the implementer's contract: subsystems, data flow, the speak-vs-abstain decision function, and the tuning knobs.

---

## 1. Two loops, one decision

Verge runs two pipelines that share no synchronous dependencies.

```
                              ┌───────────────────────┐
camera + LiDAR ──► ARSession ─┤  Fast safety loop     ├──► HazardEvent ──┐
                              │  60 Hz, on-device     │                  │
                              │  geometry only        │                  │
                              └───────────────────────┘                  ▼
                                                                ┌───────────────┐
                                                                │ HonestyScorer │
                                                                │ speak / abstain│
                                                                └───────┬───────┘
                              ┌───────────────────────┐                  │
ARFrame ──────────────────────┤  Slow narration loop  ├──► SceneDesc ────┘
                              │  1–4 Hz, on-device LM │
                              │  with abstention      │
                              └───────────────────────┘
                                                                          │
                                       ┌──────────────────────────────────┘
                                       ▼
                              ┌─────────────────────┐
                              │  Output dispatcher  │
                              │  speech / spatial   │
                              │  audio / haptics    │
                              └─────────────────────┘
```

The fast loop runs at the ARKit frame rate (60 Hz). It does no inference — only geometry over the smoothed depth map and the classified mesh. It produces `HazardEvent` values, e.g. *"step-down 0.9 m at 11 o'clock, confidence high"*, with no narration.

The slow loop runs at 1–4 Hz (thermal- and battery-aware). It feeds a downsampled `ARFrame.capturedImage` plus a snapshot of the live ARKit map into a `LanguageModelSession` and decodes a `SceneDescription` `@Generable` that contains its own self-reported confidence.

Both feeds converge at `HonestyScorer`. It is the only component that decides what the user hears.

The slow loop is allowed to be late, to error, or to time out. None of those events stop the fast loop. A hazard warning is never delayed by the LLM.

---

## 2. Subsystems

### 2.1 SensingKit (fast loop)

| Component | Responsibility |
|---|---|
| `ARSessionController` | Owns the single `ARSession`. Enables `.sceneDepth`, `.smoothedSceneDepth`, `.meshWithClassification`, horizontal+vertical plane detection. Sole camera consumer. |
| `SensorFrame` | A `Sendable` snapshot copied off the `ARFrame` (which is not `Sendable`): timestamp, capturedImage `CVPixelBuffer`, depthMap, confidenceMap, camera transform, intrinsics, classified-mesh anchors. |
| `DepthUnprojector` | Pure-math helper. Given a depth pixel (u, v, z) and the camera intrinsics + transform, returns a world-space `simd_float3`. |
| `GroundPlaneEstimator` | Maintains the dominant horizontal floor plane in world space from the live mesh anchors. RANSAC fallback if no plane anchor exists yet. |
| `StepDownDetector` | Scans the forward cone (±25° around forward, 0.5–3.0 m range). Any cluster of high-confidence depth points more than 12 cm below the ground plane is a step-down candidate. |
| `ProximityScanner` | Reports the closest high-confidence depth return in each of left / center / right sectors. Threshold for "close": 1.2 m, tunable. |
| `HazardEvent` | Output type. Fields: `kind` (`stepDown`, `stepUp`, `proximity`, `ledge`, `mesh:wall|door|...`), `bearing` (`left|center|right`), `distance` (meters), `confidence` (`low|medium|high` from `ARConfidenceLevel`), `timestamp`. |

The sensing loop lives on a `@SensorActor` global actor. It never touches the main actor.

### 2.2 VisionKit (slow loop)

| Component | Responsibility |
|---|---|
| `VergeLanguageBackend` (protocol) | The narration surface, abstracted from the concrete model. Default impl wraps `LanguageModelSession` with `SystemLanguageModel.default`. `PrivateCloudComputeLanguageModel` swap is a one-line change. |
| `SceneDescriber` | Holds one long-lived `LanguageModelSession` per walking trip. Builds the prompt from the latest `SensorFrame` and the most recent confirmed `HazardEvent`s. Decodes a `SceneDescription` `@Generable`. Catches `.exceededContextWindowSize` → condenses transcript. |
| `SceneDescription` | `@Generable` struct. `urgency` is declared FIRST so streaming surfaces it before the verbose narration. Fields: `urgency` (`immediate|soon|ambient`), `salientObjects` (`@Guide(.maximumCount(4))`), `narration` (single sentence, max 12 words), `confidence` (0.0–1.0). |
| `VergeTools` | The `Tool` set passed to the session: `LocateNearestCrosswalkTool`, `CheckTrafficSignalTool`, `HonestyAuditTool`, plus `OCRTool` and `BarcodeReaderTool` from WWDC 2026 when `@available(iOS 26.4, *)`. |
| `NarrationCadence` | Throttles the loop. Idle scene → 0.25 Hz. Active hazard zone → 4 Hz. Thermal `.serious` → ARKit-only beacons. |

The vision loop lives on a `@VisionActor` global actor. It is allowed to be slow, to fail, and to drop turns without affecting safety output.

### 2.3 HonestyKit (the wedge)

The component that makes Verge *Verge*. Pure logic, no Apple framework imports, fully unit-testable.

| Component | Responsibility |
|---|---|
| `HonestyScorer` | Inputs: the latest `SceneDescription` from VisionKit, the live `HazardEvent` window from SensingKit (last 1.0 s). Output: `Guidance`. |
| `AgreementResult` | Per-claim verdict: `confirmed` (LM said X, depth shows X), `contradicted` (LM said clear, depth shows obstacle), `unsupported` (LM made a claim depth can't see), `irrelevant` (depth has nothing to say about it). |
| `AbstentionPolicy` | The thresholds. Defaults: any `contradicted` claim → abstain. Any `unsupported` claim about distance → strip the distance. Self-reported `confidence < 0.5` AND narration without a hedge ("I think", "I'm not sure") → rewrite as abstention. Tunable in Settings. |
| `Guidance` | Output type. `speech: String?`, `spatial: SpatialCue?`, `haptic: HapticCue?`, `rationale: String` (always populated for the debug recorder). |

This is the only file in the codebase that decides whether the user hears anything. Every change to it lands with a test.

### 2.4 OutputKit

| Component | Responsibility |
|---|---|
| `OutputDispatcher` | Receives `Guidance`. Routes to the three output channels. Enforces "never speak over yourself" — speech is the only single-channel resource. |
| `SpeechSynth` | Wraps `AVSpeechSynthesizer`. Voice selected by `.identifier` and persisted in `@AppStorage` (dodges the iOS 26 `AVSpeechSynthesisVoice(language:)` regression). Pitch and rate scale with urgency. |
| `SpatialNarrator` | Wraps `PHASEEngine`. Listener attached to camera transform composed with `CMHeadphoneMotionManager` attitude. Sources are positioned per `SpatialCue`. |
| `HapticCue` set | One `CHHapticPattern` per archetype: `sharp_tap` (immediate), `soft_double_tap` (heads-up), `continuous_proximity` (sustained close). AHAP files in the bundle so the haptic designer can iterate without a rebuild. |
| `AudioSession` setup | `.playback` + `.spokenAudio` + `.longFormAudio`. The user's podcast pauses; it does not duck. Verge is continuous guidance. |

### 2.5 Feature surface (SwiftUI)

| Feature | Screens |
|---|---|
| `WalkingFeature` | The default screen. Minimal visual; a live status line, a big stop button, and a debug overlay (depth + classification, off by default). |
| `OnboardingFeature` | Five slides + a haptic-vocabulary tutorial. Plays each `HapticCue` archetype with its meaning. |
| `SettingsFeature` | Voice selection, verbosity, abstention threshold, debug overlay toggle, region/language. |
| `DebugRecorderFeature` | Records `SensorFrame` + `Transcript` to disk so a walk can be replayed deterministically against a tuned `HonestyScorer`. The Tier B "Simulator with recorded data" demo path lives here. |

---

## 3. Data flow (one walking turn)

```
t = 0 ms     ARSession delivers frame F
t = 1 ms     ARSessionBridge copies into SensorFrame, yields to SensorActor stream
t = 2–8 ms   StepDownDetector + ProximityScanner emit HazardEvents (fast loop done)
                                                    │
                                                    │ if any HazardEvent.urgency == imminent:
                                                    └─► OutputDispatcher.tap()  (1 cycle, ~10 ms to vibrator)
t = 0–250 ms (parallel) SceneDescriber pulls a downscaled CVPixelBuffer from F.capturedImage
t = 80–600 ms          LanguageModelSession.respond(generating: SceneDescription.self)
t = 600–620 ms         HonestyScorer fuses SceneDescription with HazardEvent window
t = 620 ms             Guidance issued; OutputDispatcher routes to speech + spatial + haptic
```

The slow loop's worst-case latency does not gate the fast loop's hazard tap. That is the whole point of the split.

---

## 4. The speak-vs-abstain decision (pseudocode)

```
fn decide(scene: SceneDescription, hazards: HazardWindow, policy: AbstentionPolicy) -> Guidance:
    # 1. Fast-loop hazards always trump
    if hazards.contains(.imminent):
        return Guidance(
            speech: shortHazardPhrase(hazards.imminent),
            haptic: .sharp_tap,
            spatial: hazards.imminent.spatialCue,
            rationale: "fast-loop imminent hazard overrides narration"
        )

    # 2. Honesty check on the narration
    claims = extractClaims(scene)               # ("clear", "step down", "pole", ...)
    verdicts = claims.map { c -> verifyAgainst(hazards.last(1s), c) }

    if verdicts.any(.contradicted):
        return Guidance(
            speech: "I'm not sure what's ahead. Slow down.",
            haptic: .soft_double_tap,
            rationale: "model contradicted by depth: \(verdicts)"
        )

    # 3. Hedge enforcement
    if scene.confidence < policy.hedgeFloor and not scene.narration.containsHedge:
        return Guidance(
            speech: "I think " + scene.narration,
            haptic: nil,
            rationale: "low self-confidence; hedge inserted"
        )

    # 4. Quiet-by-default
    if scene.urgency == .ambient and !policy.verboseMode:
        return Guidance(speech: nil, rationale: "ambient + non-verbose: stay quiet")

    # 5. Trusted speak path
    return Guidance(
        speech: scene.narration,
        spatial: scene.spatialCueIfDirectional,
        haptic: .soft_heads_up if scene.urgency == .soon else nil,
        rationale: "agrees with depth window"
    )
```

The `rationale` string is always populated. The debug recorder logs it for every turn so a tester can audit *why* Verge spoke or abstained.

---

## 5. Tuning knobs

Everything in this list is exposed via `Settings` for testers, with sane defaults baked in.

| Knob | Default | Range | Subsystem |
|---|---|---|---|
| Step-down threshold (cm below ground plane) | 12 | 5–25 | SensingKit |
| Proximity warn distance (m) | 1.2 | 0.4–3.0 | SensingKit |
| Vision loop max Hz | 2.0 | 0.25–4.0 | VisionKit |
| Hedge floor (self-confidence) | 0.7 | 0.3–0.95 | HonestyKit |
| Abstention floor (self-confidence) | 0.5 | 0.2–0.8 | HonestyKit |
| Speech pitch on `.immediate` | 1.3 | 1.0–1.6 | OutputKit |
| Spatial audio cull distance (m) | 10.0 | 2.0–30.0 | OutputKit |
| Verbose mode (narrate ambient scenes) | off | on/off | HonestyKit |

---

## 6. Failure modes and the contract for each

| Failure | Verge does |
|---|---|
| `SystemLanguageModel.default.availability == .unavailable(.deviceNotEligible)` | Show hardware-requirements screen. Walking feature degrades to ARKit-only beacons (no narration, hazard taps still fire). |
| `.unavailable(.appleIntelligenceNotEnabled)` | Link to Settings. Same degraded fallback while disabled. |
| `.unavailable(.modelNotReady)` | Show downloading state, retry on focus. |
| `ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) == false` | Refuse to start the walking session. This is non-negotiable; Verge's promise requires LiDAR. |
| `LanguageModelSession.GenerationError.exceededContextWindowSize` | Condense transcript (drop turns older than 60 s except `.immediate` urgency), rebuild session, retry once. |
| Vision call > 1.5 s | Drop this turn. The previous `Guidance` persists. |
| `ProcessInfo.thermalState == .serious` | Throttle vision Hz to 0.25, narration disabled, hazard beacons continue. |
| `ProcessInfo.thermalState == .critical` | Vision off entirely. Banner advises the user to cool the device. |
| CoreHaptics engine reset | Recreate players. Pattern queue cleared; current cycle skipped. |
| AirPods disconnect mid-walk | Fall back to phone speaker for speech. Loud system beep so user knows the route changed. |

---

## 7. What is out of scope (intentionally)

- Turn-by-turn directions or GPS routing.
- Document reading, currency identification, face recognition.
- Indoor maps (v1.5).
- Cloud assistance / video-call handoff.
- Personalization beyond voice + verbosity + thresholds.

Each of these would dilute the honesty wedge. They get reconsidered post-v1 only if a clean separation can be maintained.
