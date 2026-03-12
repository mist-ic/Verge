import Testing
import VergeCore
@testable import HonestyKit

@Suite("AgreementChecker verifies claims against depth")
struct AgreementCheckerTests {

    let now: TimeInterval = 1000

    @Test("clear claim against clean window → confirmed")
    func clearWithCleanWindow() {
        let claim = Claim(kind: .clear, sourceFragment: "clear")
        let window = HazardWindow(events: [], now: now)
        #expect(AgreementChecker.check(claim: claim, against: window) == .confirmed)
    }

    @Test("clear claim against blocking proximity → contradicted")
    func clearAgainstObstacle() {
        let claim = Claim(kind: .clear, sourceFragment: "clear")
        let hazard = HazardEvent(
            kind: .proximity,
            bearing: .center,
            distance: 0.7,
            confidence: .high,
            urgency: .imminent,
            timestamp: now
        )
        let window = HazardWindow(events: [hazard], now: now)
        #expect(AgreementChecker.check(claim: claim, against: window) == .contradicted)
    }

    @Test("step-down claim matching depth → confirmed")
    func stepDownAgreement() {
        let claim = Claim(kind: .stepDown, bearing: .center, distance: 1.0, sourceFragment: "step down ahead")
        let hazard = HazardEvent(
            kind: .stepDown,
            bearing: .center,
            distance: 1.0,
            confidence: .high,
            urgency: .soon,
            timestamp: now
        )
        let window = HazardWindow(events: [hazard], now: now)
        #expect(AgreementChecker.check(claim: claim, against: window) == .confirmed)
    }

    @Test("step-down claim wrong bearing → contradicted")
    func stepDownWrongBearing() {
        let claim = Claim(kind: .stepDown, bearing: .left, distance: 1.0, sourceFragment: "step down on your left")
        let hazard = HazardEvent(
            kind: .stepDown,
            bearing: .right,
            distance: 1.0,
            confidence: .high,
            urgency: .soon,
            timestamp: now
        )
        let window = HazardWindow(events: [hazard], now: now)
        #expect(AgreementChecker.check(claim: claim, against: window) == .contradicted)
    }

    @Test("step-down claim wrong distance (>60cm) → contradicted")
    func stepDownDistanceMismatch() {
        let claim = Claim(kind: .stepDown, bearing: .center, distance: 2.5, sourceFragment: "step down")
        let hazard = HazardEvent(
            kind: .stepDown,
            bearing: .center,
            distance: 0.9,
            confidence: .high,
            urgency: .soon,
            timestamp: now
        )
        let window = HazardWindow(events: [hazard], now: now)
        #expect(AgreementChecker.check(claim: claim, against: window) == .contradicted)
    }

    @Test("crossing claim → irrelevant (depth has nothing to say)")
    func crossingIsIrrelevant() {
        let claim = Claim(kind: .crossing, sourceFragment: "crosswalk")
        let window = HazardWindow(events: [], now: now)
        #expect(AgreementChecker.check(claim: claim, against: window) == .irrelevant)
    }

    @Test("obstacle claim with no proximity events → unsupported")
    func obstacleUnsupported() {
        let claim = Claim(kind: .obstacle, bearing: .right, sourceFragment: "pole on your right")
        let window = HazardWindow(events: [], now: now)
        #expect(AgreementChecker.check(claim: claim, against: window) == .unsupported)
    }
}
