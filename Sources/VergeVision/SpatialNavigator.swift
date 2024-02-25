import ARKit
import Foundation
import simd

/// Surfaces the nearest non-floor surface ahead of the user from the live mesh.
///
/// "Ahead" is a forward cone, half-angle ~25°, range 0.3-3.0 m. We bucket by
/// the same left/center/right bearings the eventual output layer will use.
public struct SpatialNavigator: Sendable {

    public enum Bearing: String, Sendable {
        case left, center, right
    }

    public struct Hit: Sendable {
        public let bearing: Bearing
        public let distance: Float
        public let classification: MeshAnchor.MeshClassification
    }

    public init() {}

    public func scan(
        mesh: [MeshAnchor],
        headTransform: simd_float4x4
    ) -> [Bearing: Hit] {
        var result: [Bearing: Hit] = [:]

        let headPos = simd_float3(
            headTransform.columns.3.x,
            headTransform.columns.3.y,
            headTransform.columns.3.z
        )
        let forward = -simd_float3(headTransform.columns.2.x, 0, headTransform.columns.2.z)
        let normalisedForward = simd_length(forward) > 0 ? simd_normalize(forward) : forward

        for anchor in mesh {
            let anchorPos = simd_float3(
                anchor.originFromAnchorTransform.columns.3.x,
                anchor.originFromAnchorTransform.columns.3.y,
                anchor.originFromAnchorTransform.columns.3.z
            )

            let delta = anchorPos - headPos
            let dist = simd_length(delta)
            guard dist > 0.3, dist < 3.0 else { continue }

            let direction = dist > 0 ? delta / dist : delta
            let dot = simd_dot(direction, normalisedForward)
            guard dot > 0.9 else { continue }

            let bearing = Self.bearing(from: direction, forward: normalisedForward)
            let classification = dominantClassification(for: anchor)
            guard classification != .floor else { continue }

            let hit = Hit(bearing: bearing, distance: dist, classification: classification)
            if let existing = result[bearing] {
                if dist < existing.distance { result[bearing] = hit }
            } else {
                result[bearing] = hit
            }
        }

        return result
    }

    private static func bearing(from direction: simd_float3, forward: simd_float3) -> Bearing {
        let right = simd_cross(simd_float3(0, 1, 0), forward)
        let sideways = simd_dot(direction, right)
        if sideways < -0.2 { return .right }
        if sideways > 0.2 { return .left }
        return .center
    }

    private func dominantClassification(for anchor: MeshAnchor) -> MeshAnchor.MeshClassification {
        let geometry = anchor.geometry
        guard let classifications = geometry.classifications else { return .none }

        var tally: [MeshAnchor.MeshClassification: Int] = [:]
        let count = classifications.count
        let buffer = classifications.buffer.contents().bindMemory(to: UInt8.self, capacity: count)
        for i in 0..<count {
            let raw = buffer[i]
            let cls = MeshAnchor.MeshClassification(rawValue: Int(raw)) ?? .none
            tally[cls, default: 0] += 1
        }
        return tally.max(by: { $0.value < $1.value })?.key ?? .none
    }
}
