import Foundation
import simd
import VergeCore

/// Scans the forward cone for a cluster of depth points that sit notably below
/// the floor plane: a step down, a curb, a missing pavement edge.
@SensorActor
final class StepDownDetector {

    /// Vertical threshold (meters) below the ground plane that counts as a step.
    /// 12cm is a tuned compromise: low enough to catch a curb, high enough not to
    /// fire on uneven pavement.
    var dropThreshold: Float = 0.12

    /// How many qualifying points we need in a sector before raising the event.
    /// Single-pixel outliers happen at all confidence levels; clustering filters them.
    var minPointCount: Int = 18

    func scan(snapshot: SensorFrame, ground: GroundPlaneEstimator.GroundPlane) -> HazardEvent? {
        var left = 0
        var center = 0
        var right = 0
        var closestDistance = Float.infinity
        var dominantBearing: Bearing = .center

        DepthUnprojector.forwardCone(snapshot: snapshot) { world, u, _ in
            let drop = ground.height - world.y
            guard drop > self.dropThreshold else { return }

            let widthBucket = Self.bearingBucket(u: u, totalWidth: 64)
            switch widthBucket {
            case .left: left += 1
            case .center: center += 1
            case .right: right += 1
            }

            let cameraPos = snapshot.cameraTransform.columns.3
            let horizontalDist = simd_length(simd_float2(
                world.x - cameraPos.x,
                world.z - cameraPos.z
            ))
            if horizontalDist < closestDistance {
                closestDistance = horizontalDist
                dominantBearing = widthBucket
            }
        }

        let total = left + center + right
        guard total >= minPointCount, closestDistance.isFinite else {
            return nil
        }

        let urgency: HazardEvent.Urgency
        switch closestDistance {
        case ..<1.0: urgency = .imminent
        case ..<2.0: urgency = .soon
        default: urgency = .ambient
        }

        return HazardEvent(
            kind: .stepDown,
            bearing: dominantBearing,
            distance: Double(closestDistance),
            confidence: ground.fromAnchor ? .high : .medium,
            urgency: urgency,
            timestamp: snapshot.timestamp
        )
    }

    private static func bearingBucket(u: Int, totalWidth: Int) -> Bearing {
        let third = totalWidth / 3
        switch u {
        case ..<third: return .left
        case (totalWidth - third)...: return .right
        default: return .center
        }
    }
}
