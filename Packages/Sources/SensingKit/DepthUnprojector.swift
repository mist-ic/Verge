import CoreVideo
import Foundation
import simd
import VergeCore

/// Pure math. Given a pixel in the depth map (which is smaller than the captured
/// image) and the camera intrinsics, returns a world-space point.
///
/// The depth map is 256x192 on iPhone Pro, the captured image is 1920x1440 or
/// similar. We have to scale (u, v) by the resolution ratio before applying the
/// inverse intrinsics — forgetting this was the second-most-common bug in v0.3.
public enum DepthUnprojector {

    public static func worldPoint(
        depthU: Int,
        depthV: Int,
        depthMapSize: CGSize,
        depthMeters: Float,
        intrinsics: simd_float3x3,
        capturedSize: CGSize,
        cameraTransform: simd_float4x4
    ) -> simd_float3 {
        let scaleX = Float(capturedSize.width / depthMapSize.width)
        let scaleY = Float(capturedSize.height / depthMapSize.height)
        let imageU = Float(depthU) * scaleX
        let imageV = Float(depthV) * scaleY

        let screen = simd_float3(imageU, imageV, 1)
        let local = simd_inverse(intrinsics) * screen * depthMeters

        let homogeneous = simd_float4(local.x, local.y, local.z, 1)
        let world = cameraTransform * homogeneous
        return simd_float3(world.x, world.y, world.z)
    }

    /// Iterate the high-confidence depth points in a forward-facing window and
    /// yield each as a world-space point. The window is the central rectangle
    /// of the depth map, which corresponds to "what's ahead" for a phone held
    /// camera-out at chest height.
    public static func forwardCone(
        snapshot: SensorFrame,
        confidenceFloor: UInt8 = 2,
        body: (simd_float3, Int, Int) -> Void
    ) {
        let depth = snapshot.depthMap
        let width = CVPixelBufferGetWidth(depth)
        let height = CVPixelBufferGetHeight(depth)

        CVPixelBufferLockBaseAddress(depth, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(depth, .readOnly) }

        var confidencePtr: UnsafePointer<UInt8>? = nil
        var confidenceStride = 0
        if let confidence = snapshot.confidenceMap {
            CVPixelBufferLockBaseAddress(confidence, .readOnly)
            confidencePtr = CVPixelBufferGetBaseAddress(confidence)?
                .assumingMemoryBound(to: UInt8.self)
            confidenceStride = CVPixelBufferGetBytesPerRow(confidence)
        }
        defer {
            if let confidence = snapshot.confidenceMap {
                CVPixelBufferUnlockBaseAddress(confidence, .readOnly)
            }
        }

        guard let depthPtr = CVPixelBufferGetBaseAddress(depth)?
            .assumingMemoryBound(to: Float32.self) else { return }
        let depthStride = CVPixelBufferGetBytesPerRow(depth) / MemoryLayout<Float32>.size

        let uStart = width / 4
        let uEnd = width - uStart
        let vStart = height / 3
        let vEnd = height - vStart

        let depthSize = CGSize(width: width, height: height)

        for v in vStart..<vEnd {
            for u in uStart..<uEnd {
                let z = depthPtr[v * depthStride + u]
                guard z.isFinite, z > 0.05, z < 8.0 else { continue }

                if let confPtr = confidencePtr {
                    let conf = confPtr[v * confidenceStride + u]
                    guard conf >= confidenceFloor else { continue }
                }

                let world = worldPoint(
                    depthU: u,
                    depthV: v,
                    depthMapSize: depthSize,
                    depthMeters: z,
                    intrinsics: snapshot.intrinsics,
                    capturedSize: snapshot.imageResolution,
                    cameraTransform: snapshot.cameraTransform
                )
                body(world, u, v)
            }
        }
    }
}
