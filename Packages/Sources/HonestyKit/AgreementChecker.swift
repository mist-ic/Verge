import Foundation
import VergeCore

/// Per-claim verdict against the hazard window.
///
/// The contract:
///  - `.confirmed`     depth shows what the model said
///  - `.contradicted`  depth shows the opposite (model said clear, depth says obstacle)
///  - `.unsupported`   model made a specific claim depth can't verify (e.g. distance to a door)
///  - `.irrelevant`    depth has nothing to say about this claim (e.g. crosswalk identity)
public enum AgreementChecker {

    public static func check(claim: Claim, against window: HazardWindow) -> AgreementResult {
        switch claim.kind {
        case .clear:
            return checkClear(window: window)
        case .stepDown:
            return checkStepDown(claim: claim, window: window)
        case .stepUp:
            return checkStepUp(claim: claim, window: window)
        case .obstacle:
            return checkObstacle(claim: claim, window: window)
        case .door, .wall:
            return checkMesh(claim: claim, window: window)
        case .crossing:
            return .irrelevant
        }
    }

    private static func checkClear(window: HazardWindow) -> AgreementResult {
        let recent = window.recent(within: 1.0)
        let blockingHazard = recent.first { ev in
            (ev.kind == .stepDown || ev.kind == .proximity || ev.kind == .ledge)
                && ev.urgency != .ambient
                && ev.confidence == .high
        }
        if blockingHazard != nil {
            return .contradicted
        }
        return .confirmed
    }

    private static func checkStepDown(claim: Claim, window: HazardWindow) -> AgreementResult {
        guard let match = window.recent(within: 1.0).first(where: { $0.kind == .stepDown }) else {
            return .unsupported
        }
        if let bearing = claim.bearing, bearing != match.bearing {
            return .contradicted
        }
        if let claimedDistance = claim.distance,
           abs(claimedDistance - match.distance) > 0.6 {
            return .contradicted
        }
        return .confirmed
    }

    private static func checkStepUp(claim: Claim, window: HazardWindow) -> AgreementResult {
        guard let match = window.recent(within: 1.0).first(where: { $0.kind == .stepUp }) else {
            return .unsupported
        }
        if let bearing = claim.bearing, bearing != match.bearing {
            return .contradicted
        }
        return .confirmed
    }

    private static func checkObstacle(claim: Claim, window: HazardWindow) -> AgreementResult {
        let proximity = window.recent(within: 1.0).filter { $0.kind == .proximity }
        guard !proximity.isEmpty else { return .unsupported }
        if let bearing = claim.bearing {
            if proximity.contains(where: { $0.bearing == bearing }) {
                return .confirmed
            }
            return .contradicted
        }
        return .confirmed
    }

    private static func checkMesh(claim: Claim, window: HazardWindow) -> AgreementResult {
        let candidates = window.recent(within: 1.0).filter {
            switch claim.kind {
            case .door: return $0.kind == .meshDoor
            case .wall: return $0.kind == .meshWall
            default: return false
            }
        }
        return candidates.isEmpty ? .unsupported : .confirmed
    }
}
