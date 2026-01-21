import Foundation

/// What the slow loop tells the rest of the system.
///
/// This mirrors the @Generable struct in VisionKit but lives in VergeCore
/// because HonestyKit needs to reason about it without importing FoundationModels.
/// VisionKit converts between its @Generable representation and this struct
/// at the layer boundary.
public struct SceneDescription: Sendable, Hashable, Codable {
    public enum Urgency: String, Sendable, Hashable, Codable {
        case immediate
        case soon
        case ambient
    }

    public struct SalientObject: Sendable, Hashable, Codable {
        public let label: String
        public let bearing: Bearing
        public let confidence: Double

        public init(label: String, bearing: Bearing, confidence: Double) {
            self.label = label
            self.bearing = bearing
            self.confidence = confidence
        }
    }

    public let urgency: Urgency
    public let salientObjects: [SalientObject]
    public let narration: String
    public let confidence: Double
    public let timestamp: TimeInterval

    public init(
        urgency: Urgency,
        salientObjects: [SalientObject],
        narration: String,
        confidence: Double,
        timestamp: TimeInterval
    ) {
        self.urgency = urgency
        self.salientObjects = salientObjects
        self.narration = narration
        self.confidence = confidence
        self.timestamp = timestamp
    }

    /// Narration with no leading hedge ("I think", "I'm not sure if").
    /// Used by HonestyKit to decide whether the model is owning its uncertainty.
    public var containsHedge: Bool {
        let lower = narration.lowercased()
        return Self.hedgePhrases.contains { lower.contains($0) }
    }

    private static let hedgePhrases: [String] = [
        "i think",
        "i'm not sure",
        "i am not sure",
        "might be",
        "looks like",
        "i can't tell",
        "i cannot tell",
        "possibly",
    ]
}
