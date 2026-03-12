import Testing
@testable import VergeCore

@Suite("SceneDescription hedge detection")
struct SceneDescriptionHedgeTests {

    @Test(arguments: [
        "I think it's clear.",
        "I'm not sure if that's a pole.",
        "Looks like a doorway.",
        "Possibly a step down.",
        "I can't tell what's ahead.",
    ])
    func detectsHedge(narration: String) {
        let scene = SceneDescription(
            urgency: .ambient,
            salientObjects: [],
            narration: narration,
            confidence: 0.5,
            timestamp: 0
        )
        #expect(scene.containsHedge == true)
    }

    @Test(arguments: [
        "Pole on your right.",
        "Step down ahead.",
        "Clear for a few steps.",
        "Doorway on your left.",
    ])
    func doesNotDetectHedge(narration: String) {
        let scene = SceneDescription(
            urgency: .ambient,
            salientObjects: [],
            narration: narration,
            confidence: 0.85,
            timestamp: 0
        )
        #expect(scene.containsHedge == false)
    }
}
