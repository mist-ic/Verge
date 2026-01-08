import ARKit
import Foundation
import Observation
import RealityKit

/// Owns the ARKitSession and the providers we need.
///
/// One reconstruction provider, one world tracker, one plane detector. All on the
/// same session because the providers share session state and starting them
/// separately just adds latency without buying anything.
@MainActor
@Observable
public final class WorldExperience {

    public let rootEntity = Entity()

    private let session = ARKitSession()
    private let reconstruction = SceneReconstructionProvider(modes: [.classification])
    private let worldTracking = WorldTrackingProvider()
    private let planeDetection = PlaneDetectionProvider(alignments: [.horizontal, .vertical])

    private(set) public var meshAnchors: [UUID: MeshAnchor] = [:]
    private(set) public var planeAnchors: [UUID: PlaneAnchor] = [:]
    private let debugOverlay = MeshDebugOverlay()
    private var running = false

    public init() {
        rootEntity.addChild(debugOverlay.entity)
    }

    public func start() async {
        guard !running else { return }
        do {
            try await session.run([reconstruction, worldTracking, planeDetection])
            running = true
        } catch {
            print("Verge: ARKitSession.run failed: \(error)")
        }
    }

    public func stop() async {
        guard running else { return }
        session.stop()
        running = false
        meshAnchors.removeAll()
        planeAnchors.removeAll()
        debugOverlay.clear()
    }

    public func runProviders() async {
        async let mesh: Void = consumeMeshUpdates()
        async let planes: Void = consumePlaneUpdates()
        _ = await (mesh, planes)
    }

    public func refreshDebugOverlay() {
        debugOverlay.update(with: Array(meshAnchors.values))
    }

    private func consumeMeshUpdates() async {
        for await update in reconstruction.anchorUpdates {
            switch update.event {
            case .added, .updated:
                meshAnchors[update.anchor.id] = update.anchor
            case .removed:
                meshAnchors.removeValue(forKey: update.anchor.id)
            }
        }
    }

    private func consumePlaneUpdates() async {
        for await update in planeDetection.anchorUpdates {
            switch update.event {
            case .added, .updated:
                planeAnchors[update.anchor.id] = update.anchor
            case .removed:
                planeAnchors.removeValue(forKey: update.anchor.id)
            }
        }
    }
}
