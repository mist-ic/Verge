# Verge — Who We're Building For

> Design rationale for the user Verge serves: blind and low-vision adults walking through unfamiliar outdoor space. This document is the "why" behind every behavior decision. It is not a research summary, it is the spec for what kind of companion Verge has to be.

---

## The core insight that shapes everything

Today's AI vision apps for blind users fail in a specific, repeating way: they narrate a guess in the same confident tone as a fact. The cost of that for a sighted user is a wrong answer. The cost for a blind user is walking into something.

The design consequence is the whole product: Verge's job isn't to describe *more*, it is to describe *honestly*. Every behavior below serves that one idea. If a feature would dilute it, it doesn't ship.

---

## Pain points the design has to defeat

| Pain point | What Verge does about it |
|---|---|
| Confident wrong answers ("it told me the path was clear; it wasn't") | Verify every claim against the LiDAR depth map before speaking. Abstain when the two disagree. This is the #1 requirement. |
| Constant chatter / information overload | Speak less. Short phrases, only what changes the next few steps. Silence is a feature. |
| Latency ("by the time it spoke, I'd already stepped") | Run a fast on-device safety loop separate from the slower narration loop. Hazard warnings never wait on scene description. |
| "A step ahead" is meaningless without distance | Always ground in measured distance. "Step down, about one metre" never "a step somewhere ahead." |
| Hands are already full (cane, possibly a dog) | Output is audio + haptics. Zero looking at the screen, minimal touching the phone. |
| Robotic narration | Calm, plain phrasing. "Clear to your left" not "Object detected, bearing 270 degrees." |
| Drop-offs are the scary ones | Prioritize vertical hazards (steps down, curbs, edges) over scenery. |

---

## What good guidance sounds like

Short. Calm. Directional. Soonest-first.

- *"Step down, just ahead."*
- *"Pole on your right, move slightly left."*
- *"Clear for a few steps."*
- *"I'm not sure what's ahead. Slow down."* — the honesty behavior
- Not: *"There is a tree, a bench, a person walking a dog, a blue car, and a building with seven windows."*

Spatial audio puts "on your right" actually on the right. Haptics carry urgency: a sharp tap means something close, act now.

---

## Hard design principles (non-negotiable)

1. **Supplement, never replace.** Verge assists a cane or guide dog. It is never the only source of safety. Onboarding says this in plain words.
2. **When unsure, say so.** Abstention is correct behavior, not a failure. A quiet "I'm not sure" beats a confident guess every time.
3. **Measured beats described.** A LiDAR distance outranks a model's verbal claim. On disagreement, trust the sensor and lower confidence.
4. **Less talking.** Default to quiet. Speak only for what changes the next few steps.
5. **Conservative on hazards.** Over-warn on steps, drop-offs, close obstacles. Under-narrate harmless scenery.
6. **Dignity.** Calm adult tone. Never childish, never alarmist, never pitying.

---

## How this informs scope

These principles narrow v1 ruthlessly:

- **Outdoor walking, hazards-first** — drop-offs, poles, parked obstacles, doorways. Not menu reading, currency, face recognition. Those belong to other apps; mixing them in dilutes the honesty wedge.
- **AirPods + spatial audio + haptics** — no visual UI beyond a minimal status screen. The phone is in a pocket or lanyard, camera out.
- **No turn-by-turn directions** — Verge doesn't pretend to be Maps. It tells you what's in front of you, honestly.
- **No remote assistance fallback** — Verge does what it can on-device and abstains when it can't. It does not silently hand off to a stranger on a video call.

---

_Companion to [README.md](README.md) and [build-notes.md](build-notes.md)._
