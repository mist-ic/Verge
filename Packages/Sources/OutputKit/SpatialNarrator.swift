import Foundation
import PHASE
import CoreMotion
import simd
import VergeCore

/// PHASE-driven binaural audio for non-speech cues.
///
/// The listener transform is composed of the camera transform (from ARKit)
/// and the head pose delta (from CMHeadphoneMotionManager). Without the head
/// pose, turning the head doesn't move the audio source — which sounds wrong
/// the first time you try it.
@MainActor
public final class SpatialNarrator {

    private let engine: PHASEEngine
    private let listener: PHASEListener
    private let mixer: PHASESpatialMixerDefinition
    private let headphoneMotion = CMHeadphoneMotionManager()
    private var cameraTransform: simd_float4x4 = matrix_identity_float4x4
    private var headAttitude: simd_float4x4 = matrix_identity_float4x4

    private static let assetIDs: [HapticCue: String] = [
        .sharpTap: "evt_ping_close",
        .softHeadsUp: "evt_ping_heads_up",
        .softDoubleTap: "evt_ping_soft_double",
        .continuousProximity: "evt_ping_continuous",
    ]

    public init() throws {
        self.engine = PHASEEngine(updateMode: .automatic)
        self.listener = PHASEListener(engine: engine)
        try engine.rootObject.addChild(listener)

        guard let pipeline = PHASESpatialPipeline(flags: [.directPathTransmission]) else {
            throw SpatialError.pipelineUnavailable
        }
        let mixer = PHASESpatialMixerDefinition(spatialPipeline: pipeline)
        let distance = PHASEGeometricSpreadingDistanceModelParameters()
        distance.rolloffFactor = 1.0
        distance.fadeOutParameters = PHASEDistanceModelFadeOutParameters(cullDistance: 10.0)
        mixer.distanceModelParameters = distance
        self.mixer = mixer

        try engine.start()
        try registerSoundAssets()
    }

    public enum SpatialError: Error {
        case pipelineUnavailable
        case missingResource(String)
    }

    public func startHeadTracking() {
        guard headphoneMotion.isDeviceMotionAvailable else { return }
        headphoneMotion.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let motion else { return }
            let m = motion.attitude.rotationMatrix
            self.headAttitude = simd_float4x4(
                simd_float4(Float(m.m11), Float(m.m12), Float(m.m13), 0),
                simd_float4(Float(m.m21), Float(m.m22), Float(m.m23), 0),
                simd_float4(Float(m.m31), Float(m.m32), Float(m.m33), 0),
                simd_float4(0, 0, 0, 1)
            )
            self.refreshListener()
        }
    }

    public func stopHeadTracking() {
        headphoneMotion.stopDeviceMotionUpdates()
    }

    public func updateCameraTransform(_ transform: simd_float4x4) {
        cameraTransform = transform
        refreshListener()
    }

    public func play(_ cue: SpatialCue, haptic: HapticCue) {
        guard let assetID = Self.assetIDs[haptic] else { return }

        let source = PHASEPointSource(engine: engine)
        let position = listener.transform * positionFor(cue: cue)
        source.transform = position
        do {
            try engine.rootObject.addChild(source)
        } catch {
            Log.output.error("PHASE addChild failed: \(error.localizedDescription, privacy: .public)")
            return
        }

        let params = PHASEMixerParameters()
        params.addSpatialMixerParameters(identifier: mixer.identifier, source: source, listener: listener)
        do {
            let event = try PHASESoundEvent(engine: engine, assetIdentifier: assetID, mixerParameters: params)
            event.start { [weak self, source] _ in
                self?.engine.rootObject.removeChild(source)
            }
        } catch {
            Log.output.error("PHASESoundEvent failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func refreshListener() {
        listener.transform = cameraTransform * headAttitude
    }

    private func registerSoundAssets() throws {
        for (cue, id) in Self.assetIDs {
            let resource = cue.resourceName
            guard let url = Bundle.main.url(forResource: resource, withExtension: "wav") else {
                throw SpatialError.missingResource(resource)
            }
            try engine.assetRegistry.registerSoundAsset(
                url: url,
                identifier: resource,
                assetType: .resident,
                channelLayout: nil,
                normalizationMode: .dynamic
            )
            let sampler = PHASESamplerNodeDefinition(soundAssetIdentifier: resource, mixerDefinition: mixer)
            sampler.playbackMode = .oneShot
            try engine.assetRegistry.registerSoundEventAsset(rootNode: sampler, identifier: id)
        }
    }

    private func positionFor(cue: SpatialCue) -> simd_float4x4 {
        let bearingAngle: Float
        switch cue.bearing {
        case .left: bearingAngle = .pi / 4
        case .center: bearingAngle = 0
        case .right: bearingAngle = -.pi / 4
        }
        let x = Float(cue.distance) * sin(bearingAngle)
        let z = -Float(cue.distance) * cos(bearingAngle)
        return simd_float4x4(
            simd_float4(1, 0, 0, 0),
            simd_float4(0, 1, 0, 0),
            simd_float4(0, 0, 1, 0),
            simd_float4(x, 0, z, 1)
        )
    }
}

extension HapticCue {
    var resourceName: String {
        switch self {
        case .sharpTap: return "ping_close"
        case .softHeadsUp: return "ping_heads_up"
        case .softDoubleTap: return "ping_soft_double"
        case .continuousProximity: return "ping_continuous"
        }
    }
}
