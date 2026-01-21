import Foundation
import CoreVideo
import simd

/// A snapshot copied off an ARFrame so it can cross actor boundaries safely.
///
/// ARFrame itself is not Sendable, so the sensor pipeline copies what it needs
/// into this struct inside the delegate callback before yielding to the async stream.
/// Doing the copy off the actor was a measurable win; an earlier version that
/// passed the ARFrame across boundaries fought the type system and lost.
public struct SensorFrame: @unchecked Sendable {
    public let timestamp: TimeInterval
    public let capturedImage: CVPixelBuffer
    public let depthMap: CVPixelBuffer
    public let confidenceMap: CVPixelBuffer?
    public let cameraTransform: simd_float4x4
    public let intrinsics: simd_float3x3
    public let imageResolution: CGSize

    public init(
        timestamp: TimeInterval,
        capturedImage: CVPixelBuffer,
        depthMap: CVPixelBuffer,
        confidenceMap: CVPixelBuffer?,
        cameraTransform: simd_float4x4,
        intrinsics: simd_float3x3,
        imageResolution: CGSize
    ) {
        self.timestamp = timestamp
        self.capturedImage = capturedImage
        self.depthMap = depthMap
        self.confidenceMap = confidenceMap
        self.cameraTransform = cameraTransform
        self.intrinsics = intrinsics
        self.imageResolution = imageResolution
    }
}

/// CVPixelBuffer is a CoreFoundation type with its own thread safety guarantees.
/// We mark the struct @unchecked Sendable because the buffers we hold are
/// read-only across actors and ARKit retains them until the next frame replaces them.
/// If you ever start writing into one of these buffers, this contract breaks.
