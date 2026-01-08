# Verge — What We're Building and Why

> The north-star document for Verge. Read this first. It defines what Verge is, who it's for, the core experience, the one thing that makes it different, why it runs entirely on the device, and the vision arc behind it. Companion docs: [user-needs.md](user-needs.md) (what real blind/low-vision users actually struggle with), [build-notes.md](build-notes.md) (how this gets built).

---

## In one line

**Verge is an iPhone app that helps blind and low-vision people walk through the world — it looks through the phone's camera and depth sensor, and speaks the path ahead into their AirPods, calmly and in plain language.**

And the thing that makes it different: **it tells you what it actually *knows* versus what it's only *guessing*.** When it isn't sure, it says so — instead of confidently sending someone the wrong way.

---

## The problem

A blind or low-vision person walking an unfamiliar street is solving a constant, exhausting puzzle: *Where's the edge of the pavement? Is that a pole or a person? Where's the doorway? Is it safe to step?* The white cane and guide dog are brilliant but local — they tell you about the half-metre right in front of you, not "there's a parked scooter blocking the path five steps ahead, move slightly right."

A wave of AI apps now try to fill that gap by describing the scene out loud. The problem with them is consistent: **they describe everything with the same confident voice, whether they're certain or completely making it up.** For someone betting their physical safety on what the phone says, a confident wrong answer is worse than no answer. (See [user-needs.md](user-needs.md) for the design rationale that follows from this.)

That confidence-without-honesty gap is the hole Verge is built to fill.

---

## Who it's for

- **Primary:** blind and low-vision adults who already use an iPhone and AirPods, moving through **outdoor, unfamiliar spaces** — streets, crossings, finding an entrance, getting from a drop-off point to a door.
- **Secondary (later):** the "arriving somewhere new" indoor moment — walking into an unfamiliar building, a friend's home, a lobby.

This is a **supplement to the cane or guide dog, never a replacement.** That framing is core to the product, not a disclaimer — it shapes every safety decision below.

---

## The core experience

The user puts in their AirPods, slips the phone in a shirt pocket or lanyard (camera facing out) or holds it, and walks. Verge runs a continuous loop:

1. **See** — the phone's camera and LiDAR depth sensor capture the scene ahead.
2. **Understand** — an on-device AI model reads the scene ("pavement continues, a pole on the right, a step down ahead") *and* the depth sensor measures exactly how far away each thing is.
3. **Check** — Verge cross-references the two: does what the AI *says* match what the depth sensor *measures*? This is the honesty step.
4. **Speak** — it narrates the next few steps in calm, short phrases through the AirPods, using spatial audio so direction is intuitive ("step down, just ahead… clear to your left"). Light haptic taps reinforce urgent things (an obstacle close on the right).
5. **Abstain when unsure** — if the AI and the depth measurement disagree, or confidence is low, Verge says *"I'm not sure what's ahead — slow down"* instead of inventing a confident answer.

The feeling we're going for: **a calm, trustworthy companion that talks like a careful human guide — not a chatty robot that never shuts up and occasionally lies.**

---

## The one thing that makes Verge different: measured vs. guessed

Most assistive-vision apps do two things side by side: detect obstacles (with sensors) *and* describe scenes (with an AI model). **Nobody fuses them to grade their own trustworthiness.**

Verge's wedge is exactly that fusion:

- Every spoken claim about distance or safety is **anchored to a real depth measurement** from the LiDAR sensor. "Step down, about one metre ahead" is said only when the sensor actually measured a drop at ~1 m.
- When the AI wants to say something the sensor can't confirm, Verge **down-weights it or abstains.**
- The user hears the difference: confident, grounded guidance when Verge knows; an honest *"I'm not sure"* when it doesn't.

**Framing discipline (important, keep this exact):** Verge's claim is **verification and abstention** — *"it refuses to guess about your safety"* — **not** *"it never makes mistakes"* or *"it eliminates AI hallucination."* It constrains what it says to what it can verify, and stays quiet otherwise. That's an honest, defensible promise; the stronger claim is not.

---

## Why it all runs on the device (no cloud)

This isn't a privacy slogan bolted on — for this product, on-device is a hard requirement for four independent reasons:

1. **Safety can't wait for a network.** Guidance about a step or an obstacle has to be instant. Round-tripping video to a server adds delay you can't afford when someone is mid-stride.
2. **It has to work with no signal.** Streets, underpasses, rural areas, dead zones. A navigation aid that dies without bars is useless exactly when it's needed.
3. **A camera pointed at the world, all day, is the most sensitive data imaginable.** Faces, homes, license plates, the user's entire daily life. None of that should ever leave the phone. On-device means it physically can't.
4. **It's the Apple-native way.** The Neural Engine, on-device Foundation Models, and LiDAR exist precisely to make this possible without the cloud — Verge is built to show that.

---

## The vision arc — where this came from and where it's going

**The spark (2024).** When Apple Vision Pro launched, it made spatial computing feel real — a device that genuinely understands the 3D space around you. The immediate thought: *this is the future of helping someone who can't see navigate the world.* (The grandmother thread is the human root of why sight-and-independence matters here — watching vision loss take independence is what makes this personal, not abstract.)

**The pause (2024–25).** Vision Pro was a $3,500 headset almost nobody owned — the wrong device to actually help anyone today. So the idea sat.

**Now (2026).** Two things changed at once: **on-device Foundation Models** made private, offline scene-understanding real on a phone, and the iPhone people *already carry* has the LiDAR sensor that makes "measured vs. guessed" possible. Suddenly the right hardware is the one already in a blind person's pocket. So Verge gets built — **on iPhone, today.**

**Where it's going (the thesis).** The iPhone is the *right device now*, but it's also a **precursor.** When Apple's rumored smart glasses arrive — a hands-free camera at eye level, always ready — the exact engine Verge is built around (see → understand → check → speak, all on-device) moves straight onto the device where assistive navigation finally becomes effortless and invisible. **Verge on iPhone is the proving ground for Verge on Apple's glasses.** Building it now means being ready the day that hardware ships.

---

## Scope: what v1 is (and isn't)

**v1 is outdoor-first**, because that's where the need is greatest — moving through streets and finding entrances. The core demo is the walking-guidance loop above, centered on the measured-vs-guessed honesty behavior.

A lighter **indoor "arriving" mode** (walking into an unfamiliar building or home) is a fast-follow — and worth noting it's the *easier, safer* environment to demo in (controlled, no traffic), so it may double as the cleanest way to *show* Verge even if outdoor is the headline use.

**Not in v1:** turn-by-turn GPS routing, reading documents/currency, face recognition. Verge does one thing — honest, grounded walking guidance — and does it well.

---

## What "good" looks like (the demo that sells it)

A single, honest, jaw-dropping moment: **the abstention contrast.**

> Point Verge at a scene where the AI *wants* to say "clear path ahead," but the depth sensor reads an obstacle at 0.8 m. Verge doesn't repeat the AI. It says: *"I'm not sure — something's close. Slow down."*

That one moment shows the whole thesis: an assistive app that's honest about the limits of its own sight. Everything else in the build serves making that moment real and repeatable.

---

## How it's built

Native iPhone app, Swift 6.2 / SwiftUI on iOS 26. ARKit + LiDAR for depth, on-device Apple Intelligence (Foundation Models framework, image input via WWDC 2026 additions) for scene understanding, PHASE for spatial audio, AVSpeechSynthesizer for speech, Core Haptics for tactile cues. Built and tested on iPhone 17 Pro. The two-loop architecture and the honesty layer live in their own SPM modules — see [docs/architecture.md](docs/architecture.md) for the module graph and [docs/05-verge-spec.md](docs/05-verge-spec.md) for the spec.

---

## What's in this repo

- [build-notes.md](build-notes.md) — stack overview
- [user-needs.md](user-needs.md) — design rationale
- [docs/05-verge-spec.md](docs/05-verge-spec.md) — architecture spec
- [docs/architecture.md](docs/architecture.md) — module graph
- [docs/screenshots/](docs/screenshots/) — UI mockups
- `Verge/` — app target
- `Packages/` — `VergeCore`, `SensingKit`, `VisionKit`, `HonestyKit`, `OutputKit`
- `legacy/2024-visionos-prototype/` — the original Vision Pro prototype, shelved July 2024

## Status

v0.9, internal testing on iPhone 17 Pro. The honesty-layer behavior described above is implemented and demonstrable on the campus-stairs and downtown-curbs fixture routes. Public release timing tied to Apple Developer Academy review.

---

_Verge · accessibility-first, on-device, honest-by-design · Apple Developer Academy portfolio project, 2026._
