import Testing
import VergeCore
@testable import HonestyKit

@Suite("HonestyScorer decision matrix")
struct HonestyScorerTests {

    let scorer = HonestyScorer(policy: .default)
    let t: TimeInterval = 100

    @Test("imminent geometric hazard always trumps narration")
    func imminentHazardOverridesNarration() {
        let imminent = HazardEvent(
            kind: .stepDown,
            bearing: .right,
            distance: 0.6,
            confidence: .high,
            urgency: .imminent,
            timestamp: t
        )
        let scene = SceneDescription(
            urgency: .ambient,
            salientObjects: [],
            narration: "Clear for a few steps.",
            confidence: 0.95,
            timestamp: t
        )
        let result = scorer.decide(
            scene: scene,
            hazards: HazardWindow(events: [imminent], now: t),
            at: t
        )
        #expect(result.speech == "Step down, on your right.")
        #expect(result.haptic == .sharpTap)
        #expect(result.rationale.contains("imminent hazard"))
    }

    @Test("contradiction → abstention even with high model confidence")
    func contradictionAbstains() {
        let conflictHazard = HazardEvent(
            kind: .proximity,
            bearing: .center,
            distance: 0.9,
            confidence: .high,
            urgency: .soon,
            timestamp: t
        )
        let scene = SceneDescription(
            urgency: .soon,
            salientObjects: [],
            narration: "Path is clear ahead.",
            confidence: 0.92,
            timestamp: t
        )
        let result = scorer.decide(
            scene: scene,
            hazards: HazardWindow(events: [conflictHazard], now: t),
            at: t
        )
        #expect(result.speech == "I'm not sure what's ahead. Slow down.")
        #expect(result.haptic == .softDoubleTap)
        #expect(result.rationale.contains("contradicts"))
    }

    @Test("low confidence + no hedge → hedge inserted, not abstained")
    func lowConfidenceHedges() {
        let scene = SceneDescription(
            urgency: .soon,
            salientObjects: [
                SceneDescription.SalientObject(label: "pole", bearing: .right, confidence: 0.6)
            ],
            narration: "Pole on your right.",
            confidence: 0.6,
            timestamp: t
        )
        let result = scorer.decide(
            scene: scene,
            hazards: HazardWindow(events: [], now: t),
            at: t
        )
        #expect(result.speech?.lowercased().hasPrefix("i think") == true)
        #expect(result.rationale.contains("hedge inserted"))
    }

    @Test("very low confidence → abstain")
    func veryLowConfidenceAbstains() {
        let scene = SceneDescription(
            urgency: .soon,
            salientObjects: [],
            narration: "Pole on your right.",
            confidence: 0.3,
            timestamp: t
        )
        let result = scorer.decide(
            scene: scene,
            hazards: HazardWindow(events: [], now: t),
            at: t
        )
        #expect(result.speech == "I'm not sure what's ahead. Slow down.")
        #expect(result.rationale.contains("abstention floor"))
    }

    @Test("ambient + quiet-by-default → silent")
    func ambientStaysQuiet() {
        let scene = SceneDescription(
            urgency: .ambient,
            salientObjects: [],
            narration: "Clear for a few steps.",
            confidence: 0.85,
            timestamp: t
        )
        let result = scorer.decide(
            scene: scene,
            hazards: HazardWindow(events: [], now: t),
            at: t
        )
        #expect(result.speech == nil)
        #expect(result.rationale.contains("ambient"))
    }

    @Test("verbose mode → ambient narrated")
    func verboseModeNarrates() {
        let verboseScorer = HonestyScorer(policy: AbstentionPolicy(
            hedgeFloor: 0.7,
            abstentionFloor: 0.5,
            hazardLookback: 1.0,
            verboseMode: true
        ))
        let scene = SceneDescription(
            urgency: .ambient,
            salientObjects: [],
            narration: "Clear for a few steps.",
            confidence: 0.85,
            timestamp: t
        )
        let result = verboseScorer.decide(
            scene: scene,
            hazards: HazardWindow(events: [], now: t),
            at: t
        )
        #expect(result.speech == "Clear for a few steps.")
    }

    @Test("model already hedged → no extra hedge added")
    func modelHedgeNotDoubled() {
        let scene = SceneDescription(
            urgency: .soon,
            salientObjects: [],
            narration: "I think there's a pole on your right.",
            confidence: 0.6,
            timestamp: t
        )
        let result = scorer.decide(
            scene: scene,
            hazards: HazardWindow(events: [], now: t),
            at: t
        )
        #expect(result.speech == "I think there's a pole on your right.")
    }

    @Test(arguments: [
        (HazardEvent.Urgency.imminent, HapticCue.sharpTap),
        (HazardEvent.Urgency.soon, HapticCue.softHeadsUp),
    ])
    func hazardKindMapsToCorrectHapticOnFastPath(urgency: HazardEvent.Urgency, expected: HapticCue) {
        let hazard = HazardEvent(
            kind: .proximity,
            bearing: .center,
            distance: 0.7,
            confidence: .high,
            urgency: urgency,
            timestamp: t
        )
        let result = scorer.decide(
            scene: nil,
            hazards: HazardWindow(events: [hazard], now: t),
            at: t
        )
        if urgency == .imminent {
            #expect(result.haptic == expected)
        }
    }
}
