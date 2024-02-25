import ARKit
import Foundation
import RealityKit

/// Debug visualisation of the live mesh. Useful for figuring out why the
/// navigator is or isn't classifying a chair correctly.
///
/// Re-creates ModelEntity children on every refresh. Not efficient — for a
/// 2024 sketch that's fine; if this prototype ever ships, the right approach
/// is to diff updates against existing children and edit positions in place.
@MainActor
public final class MeshDebugOverlay {

    public let entity = Entity()

    private var children: [UUID: ModelEntity] = [:]
    private let material: SimpleMaterial

    public init() {
        var mat = SimpleMaterial()
        mat.color = .init(tint: .green.withAlphaComponent(0.18))
        mat.roughness = 1.0
        mat.metallic = 0.0
        self.material = mat
    }

    public func update(with anchors: [MeshAnchor]) {
        var seen: Set<UUID> = []
        for anchor in anchors {
            seen.insert(anchor.id)
            let child = children[anchor.id] ?? makeModel(for: anchor)
            child.transform = Transform(matrix: anchor.originFromAnchorTransform)
            if children[anchor.id] == nil {
                children[anchor.id] = child
                entity.addChild(child)
            }
        }
        for (id, child) in children where !seen.contains(id) {
            child.removeFromParent()
            children.removeValue(forKey: id)
        }
    }

    public func clear() {
        for child in children.values { child.removeFromParent() }
        children.removeAll()
    }

    private func makeModel(for anchor: MeshAnchor) -> ModelEntity {
        let bbox = MeshResource.generateBox(size: 0.04)
        return ModelEntity(mesh: bbox, materials: [material])
    }
}
