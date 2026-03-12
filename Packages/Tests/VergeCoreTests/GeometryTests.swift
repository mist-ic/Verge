import Testing
@testable import VergeCore

@Suite("HazardWindow surfaces hazards correctly")
struct HazardWindowTests {

    @Test("imminent prefers oldest first when tied")
    func imminentHazardSurfaces() {
        let a = HazardEvent(kind: .proximity, bearing: .right, distance: 0.5, confidence: .high, urgency: .imminent, timestamp: 1.0)
        let b = HazardEvent(kind: .stepDown, bearing: .center, distance: 1.2, confidence: .high, urgency: .soon, timestamp: 1.1)
        let window = HazardWindow(events: [a, b], now: 1.1)
        #expect(window.imminent?.bearing == .right)
    }

    @Test("recent filters by lookback")
    func recentLookback() {
        let old = HazardEvent(kind: .proximity, bearing: .left, distance: 1.0, confidence: .high, urgency: .soon, timestamp: 0.0)
        let new = HazardEvent(kind: .proximity, bearing: .right, distance: 1.0, confidence: .high, urgency: .soon, timestamp: 5.0)
        let window = HazardWindow(events: [old, new], now: 5.0)
        let recent = window.recent(within: 1.0)
        #expect(recent.count == 1)
        #expect(recent.first?.bearing == .right)
    }

    @Test("closest returns the minimum-distance hazard in bearing")
    func closestInBearing() {
        let near = HazardEvent(kind: .proximity, bearing: .center, distance: 0.8, confidence: .high, urgency: .soon, timestamp: 1.0)
        let far = HazardEvent(kind: .proximity, bearing: .center, distance: 1.5, confidence: .high, urgency: .soon, timestamp: 1.0)
        let window = HazardWindow(events: [far, near], now: 1.0)
        #expect(window.closest(in: .center)?.distance == 0.8)
    }
}

@Suite("Urgency comparison")
struct UrgencyTests {

    @Test("imminent > soon > ambient")
    func ordering() {
        #expect(HazardEvent.Urgency.imminent > .soon)
        #expect(HazardEvent.Urgency.soon > .ambient)
        #expect(HazardEvent.Urgency.imminent > .ambient)
    }
}
