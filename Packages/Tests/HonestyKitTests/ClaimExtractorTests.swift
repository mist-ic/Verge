import Testing
import VergeCore
@testable import HonestyKit

@Suite("ClaimExtractor parses narration into structured claims")
struct ClaimExtractorTests {

    @Test("clear narration extracts a single clear claim")
    func clearClaim() {
        let scene = SceneDescription(
            urgency: .ambient,
            salientObjects: [],
            narration: "Clear for a few steps.",
            confidence: 0.9,
            timestamp: 0
        )
        let claims = ClaimExtractor.extract(from: scene)
        #expect(claims.count == 1)
        #expect(claims[0].kind == .clear)
    }

    @Test("step-down narration carries bearing")
    func stepDownBearing() {
        let scene = SceneDescription(
            urgency: .soon,
            salientObjects: [],
            narration: "Step down on your right.",
            confidence: 0.8,
            timestamp: 0
        )
        let claims = ClaimExtractor.extract(from: scene)
        #expect(claims.contains { $0.kind == .stepDown && $0.bearing == .right })
    }

    @Test("distance phrase extracts meters")
    func distanceExtraction() {
        let scene = SceneDescription(
            urgency: .soon,
            salientObjects: [],
            narration: "Step down ahead about 1.2 metres.",
            confidence: 0.8,
            timestamp: 0
        )
        let claims = ClaimExtractor.extract(from: scene)
        let stepDown = claims.first { $0.kind == .stepDown }
        #expect(stepDown != nil)
        #expect(stepDown?.distance == 1.2)
    }

    @Test("obstacle narration parses pole, bollard, scooter")
    func obstacleVocabulary() {
        let phrases = [
            "Pole on your right.",
            "Bollard ahead.",
            "Scooter on your left.",
        ]
        for phrase in phrases {
            let scene = SceneDescription(
                urgency: .soon,
                salientObjects: [],
                narration: phrase,
                confidence: 0.8,
                timestamp: 0
            )
            let claims = ClaimExtractor.extract(from: scene)
            #expect(claims.contains { $0.kind == .obstacle })
        }
    }

    @Test("off-vocabulary narration produces no false claims")
    func gracefulFallback() {
        let scene = SceneDescription(
            urgency: .ambient,
            salientObjects: [],
            narration: "An indeterminate something occupies the foreground.",
            confidence: 0.5,
            timestamp: 0
        )
        let claims = ClaimExtractor.extract(from: scene)
        #expect(claims.isEmpty)
    }
}
