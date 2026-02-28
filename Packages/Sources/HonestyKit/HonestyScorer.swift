import Foundation
import VergeCore

/// The decision function. Reads scene + hazards, returns Guidance.
/// This is the only file in the codebase that decides whether the user hears anything.
public struct HonestyScorer: Sendable {

    public let policy: AbstentionPolicy

    public init(policy: AbstentionPolicy = .default) {
        self.policy = policy
    }

    public func decide(
        scene: SceneDescription?,
        hazards: HazardWindow,
        at now: TimeInterval
    ) -> Guidance {
        // 1. Imminent geometric hazard always trumps narration.
        if let imminent = hazards.imminent {
            return Guidance(
                speech: ShortPhrase.hazard(imminent),
                spatial: SpatialCue(
                    bearing: imminent.bearing,
                    distance: imminent.distance,
                    intensity: 1.0
                ),
                haptic: .sharpTap,
                rationale: "fast-loop imminent hazard overrides narration: \(imminent.kind.rawValue) \(imminent.bearing.rawValue) at \(String(format: "%.2fm", imminent.distance))",
                timestamp: now
            )
        }

        guard let scene else {
            return .silent(rationale: "no scene description available", at: now)
        }

        // 2. Honesty check against depth.
        let claims = ClaimExtractor.extract(from: scene)
        let verdicts = claims.map { ($0, AgreementChecker.check(claim: $0, against: hazards)) }

        if let contradicting = verdicts.first(where: { $0.1 == .contradicted }) {
            return Guidance(
                speech: "I'm not sure what's ahead. Slow down.",
                haptic: .softDoubleTap,
                rationale: "depth contradicts claim \(contradicting.0.kind.rawValue): verdicts = \(verdicts.map { "\($0.0.kind.rawValue)→\($0.1.rawValue)" }.joined(separator: ", "))",
                timestamp: now
            )
        }

        // 3. Self-confidence floor.
        if scene.confidence < policy.abstentionFloor {
            return Guidance(
                speech: "I'm not sure what's ahead. Slow down.",
                haptic: .softDoubleTap,
                rationale: "self-confidence \(String(format: "%.2f", scene.confidence)) below abstention floor \(policy.abstentionFloor)",
                timestamp: now
            )
        }

        // 4. Hedge enforcement.
        if scene.confidence < policy.hedgeFloor && !scene.containsHedge {
            let hedged = "I think " + scene.narration.lowercasedFirstLetter()
            return Guidance(
                speech: hedged,
                spatial: spatialCue(for: scene),
                haptic: hapticFor(urgency: scene.urgency),
                rationale: "self-confidence \(String(format: "%.2f", scene.confidence)) below hedge floor \(policy.hedgeFloor); hedge inserted",
                timestamp: now
            )
        }

        // 5. Quiet-by-default.
        if scene.urgency == .ambient && !policy.verboseMode {
            return .silent(rationale: "ambient + non-verbose: stay quiet", at: now)
        }

        // 6. Trusted speak path.
        return Guidance(
            speech: scene.narration,
            spatial: spatialCue(for: scene),
            haptic: hapticFor(urgency: scene.urgency),
            rationale: "agrees with depth: \(verdicts.map { "\($0.0.kind.rawValue)→\($0.1.rawValue)" }.joined(separator: ", "))",
            timestamp: now
        )
    }

    private func spatialCue(for scene: SceneDescription) -> SpatialCue? {
        guard let object = scene.salientObjects.first else { return nil }
        return SpatialCue(
            bearing: object.bearing,
            distance: 1.5,
            intensity: object.confidence
        )
    }

    private func hapticFor(urgency: SceneDescription.Urgency) -> HapticCue? {
        switch urgency {
        case .immediate: return .sharpTap
        case .soon: return .softHeadsUp
        case .ambient: return nil
        }
    }
}

enum ShortPhrase {
    static func hazard(_ event: HazardEvent) -> String {
        switch event.kind {
        case .stepDown:
            return "Step down, \(event.bearing.spokenForm)."
        case .stepUp:
            return "Step up, \(event.bearing.spokenForm)."
        case .proximity:
            return event.bearing == .center
                ? "Stop. Something close ahead."
                : "Close on your \(event.bearing.rawValue)."
        case .ledge:
            return "Edge, \(event.bearing.spokenForm)."
        case .meshDoor:
            return "Doorway, \(event.bearing.spokenForm)."
        case .meshWall:
            return "Wall, \(event.bearing.spokenForm)."
        case .meshWindow, .meshFloor:
            return "Heads up."
        }
    }
}

extension Bearing {
    var spokenForm: String {
        switch self {
        case .left: return "on your left"
        case .right: return "on your right"
        case .center: return "ahead"
        }
    }
}

private extension String {
    func lowercasedFirstLetter() -> String {
        guard let first else { return self }
        return first.lowercased() + dropFirst()
    }
}
