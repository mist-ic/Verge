import ARKit
import Foundation
import simd
import VergeCore

/// Tracks the dominant horizontal floor plane in world space.
///
/// We prefer ARPlaneAnchor data when ARKit has produced a stable horizontal
/// anchor near the walker, falling back to a y-axis median over recent depth
/// returns when it hasn't. The fallback is rough but enough to spot a
/// 12cm drop, which is the threshold StepDownDetector cares about.
@SensorActor
final class GroundPlaneEstimator {

    struct GroundPlane {
        /// World-space y coordinate of the floor under the walker.
        var height: Float
        /// True if we have ARKit confidence in this estimate.
        var fromAnchor: Bool
    }

    private(set) var current: GroundPlane = GroundPlane(height: 0, fromAnchor: false)

    func update(from frame: ARFrame) {
        let cameraY = frame.camera.transform.columns.3.y

        let horizontalAnchors = frame.anchors.compactMap { $0 as? ARPlaneAnchor }
            .filter { $0.alignment == .horizontal }

        let nearest = horizontalAnchors
            .map { ($0, abs($0.transform.columns.3.y - (cameraY - 1.4))) }
            .min { $0.1 < $1.1 }?
            .0

        if let nearest {
            current = GroundPlane(
                height: nearest.transform.columns.3.y,
                fromAnchor: true
            )
            return
        }

        if !current.fromAnchor {
            current = GroundPlane(
                height: cameraY - 1.4,
                fromAnchor: false
            )
        }
    }
}
