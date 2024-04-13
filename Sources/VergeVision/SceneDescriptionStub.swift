import Foundation

/// Placeholder for a real scene-describer. Returns canned strings for now so the
/// honesty layer has something to verify against.
///
/// On Vision Pro in 2024 there is no on-device language model available. The
/// path forward is either (a) wait for Apple Intelligence to land on visionOS,
/// or (b) ship a small Vision-framework + tagger combo that produces a sparse
/// description. We're not committing to either until we know which one Apple
/// supports natively.
public struct SceneDescriptionStub: Sendable {

    public init() {}

    public func describe(label: String) -> String {
        switch label {
        case "kitchen.morning":
            return "Wall on your right. Doorway ahead."
        case "office.empty":
            return "Clear path ahead."
        case "office.with-chair":
            return "Clear path ahead." // intentionally wrong: there's a chair at 0.8m
        case "hallway":
            return "Wall on your left. Door on your right."
        default:
            return "Clear path ahead."
        }
    }
}
