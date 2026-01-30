import ARKit
import Foundation
import VergeCore
import simd

public protocol SensingService: Sendable {
    func start() async throws
    func stop() async
    func frames() async -> AsyncStream<SensorFrame>
    func hazards() async -> AsyncStream<HazardEvent>
}

/// The single owner of the ARSession.
///
/// We intentionally do not allow more than one consumer of the camera. An
/// earlier version of DebugRecorder ran an AVCaptureSession alongside ARSession
/// and the two fought over the camera pipeline; recording stalled the AR loop.
/// Replaced with the captured-image stream off this controller.
@SensorActor
public final class ARSessionController: NSObject, SensingService {

    public enum SensingError: Error, Sendable {
        case lidarUnavailable
        case sceneReconstructionUnavailable
        case alreadyRunning
        case notRunning
    }

    private let session = ARSession()
    private var frameContinuation: AsyncStream<SensorFrame>.Continuation?
    private var hazardContinuation: AsyncStream<HazardEvent>.Continuation?
    private let bridge: ARSessionBridge
    private let stepDownDetector = StepDownDetector()
    private let proximityScanner = ProximityScanner()
    private let groundPlane = GroundPlaneEstimator()
    private var isRunning = false

    public override init() {
        self.bridge = ARSessionBridge()
        super.init()
        bridge.onFrame = { [weak self] frame in
            self?.handle(frame: frame)
        }
        session.delegate = bridge
    }

    public func start() async throws {
        guard !isRunning else { throw SensingError.alreadyRunning }
        guard ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) else {
            throw SensingError.lidarUnavailable
        }
        guard ARWorldTrackingConfiguration.supportsSceneReconstruction(.meshWithClassification) else {
            throw SensingError.sceneReconstructionUnavailable
        }

        let config = ARWorldTrackingConfiguration()
        config.frameSemantics.insert([.sceneDepth, .smoothedSceneDepth])
        config.sceneReconstruction = .meshWithClassification
        config.planeDetection = [.horizontal, .vertical]
        config.worldAlignment = .gravity
        config.environmentTexturing = .none

        session.run(config, options: [.resetTracking, .removeExistingAnchors])
        isRunning = true
        Log.sensing.info("ARSession started with sceneDepth + meshWithClassification")
    }

    public func stop() async {
        guard isRunning else { return }
        session.pause()
        frameContinuation?.finish()
        hazardContinuation?.finish()
        frameContinuation = nil
        hazardContinuation = nil
        isRunning = false
        Log.sensing.info("ARSession stopped")
    }

    public func frames() async -> AsyncStream<SensorFrame> {
        AsyncStream(bufferingPolicy: .bufferingNewest(60)) { continuation in
            self.frameContinuation = continuation
            continuation.onTermination = { @Sendable _ in
                Task { @SensorActor [weak self] in
                    self?.frameContinuation = nil
                }
            }
        }
    }

    public func hazards() async -> AsyncStream<HazardEvent> {
        AsyncStream(bufferingPolicy: .bufferingNewest(120)) { continuation in
            self.hazardContinuation = continuation
            continuation.onTermination = { @Sendable _ in
                Task { @SensorActor [weak self] in
                    self?.hazardContinuation = nil
                }
            }
        }
    }

    private func handle(frame: ARFrame) {
        guard let depth = frame.smoothedSceneDepth ?? frame.sceneDepth else { return }

        let snapshot = SensorFrame(
            timestamp: frame.timestamp,
            capturedImage: frame.capturedImage,
            depthMap: depth.depthMap,
            confidenceMap: depth.confidenceMap,
            cameraTransform: frame.camera.transform,
            intrinsics: frame.camera.intrinsics,
            imageResolution: CGSize(
                width: CGFloat(frame.camera.imageResolution.width),
                height: CGFloat(frame.camera.imageResolution.height)
            )
        )
        frameContinuation?.yield(snapshot)

        groundPlane.update(from: frame)

        if let event = stepDownDetector.scan(
            snapshot: snapshot,
            ground: groundPlane.current
        ) {
            hazardContinuation?.yield(event)
        }

        for event in proximityScanner.scan(snapshot: snapshot) {
            hazardContinuation?.yield(event)
        }
    }
}

/// Trampoline so the ARSessionDelegate callbacks (which arrive on an unspecified
/// queue) can reach the SensorActor without us having to make ARSessionController
/// inherit NSObject + be Sendable, which fights with the actor isolation rules.
final class ARSessionBridge: NSObject, ARSessionDelegate, @unchecked Sendable {
    var onFrame: ((ARFrame) -> Void)?

    func session(_ session: ARSession, didUpdate frame: ARFrame) {
        let cb = onFrame
        Task { @SensorActor in
            cb?(frame)
        }
    }
}
