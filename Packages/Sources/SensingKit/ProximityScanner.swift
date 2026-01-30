import Foundation
import simd
import VergeCore

/// Reports the closest high-confidence return in each of left / center / right.
/// Fires on anything inside `warnDistance`.
@SensorActor
final class ProximityScanner {

    var warnDistance: Float = 1.2

    func scan(snapshot: SensorFrame) -> [HazardEvent] {
        var closest: [Bearing: (distance: Float, world: simd_float3)] = [:]

        DepthUnprojector.forwardCone(snapshot: snapshot) { world, u, _ in
            let cameraPos = snapshot.cameraTransform.columns.3
            let dist = simd_distance(world, simd_float3(cameraPos.x, cameraPos.y, cameraPos.z))
            guard dist <= self.warnDistance else { return }

            let bearing = Self.bearingBucket(u: u, totalWidth: 64)
            if let existing = closest[bearing] {
                if dist < existing.distance {
                    closest[bearing] = (dist, world)
                }
            } else {
                closest[bearing] = (dist, world)
            }
        }

        return closest.map { bearing, hit in
            let urgency: HazardEvent.Urgency = hit.distance < 0.6 ? .imminent : .soon
            return HazardEvent(
                kind: .proximity,
                bearing: bearing,
                distance: Double(hit.distance),
                confidence: .high,
                urgency: urgency,
                timestamp: snapshot.timestamp
            )
        }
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
