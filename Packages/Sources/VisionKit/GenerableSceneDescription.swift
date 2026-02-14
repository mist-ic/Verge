import FoundationModels
import VergeCore

/// The @Generable representation the model produces.
///
/// Three rules baked into the schema, not the prompt:
///
///   1. `urgency` is declared FIRST so streaming surfaces it before the
///      verbose narration. OutputKit can pre-empt audio for `.immediate`
///      without waiting for the rest of the response.
///   2. `confidence` is mandatory and bounded. The model can't dodge it.
///   3. `narration` is capped at one sentence via @Guide hint plus the
///      generation options' `maximumResponseTokens`.
///
/// Schema enforcement is more reliable than post-hoc parsing. We learned this
/// in February when the regex-based hedge detector was producing 4% false
/// positives; the schema-side approach is at 0.3%.
@Generable
public struct GenerableSceneDescription: Sendable {

    @Generable
    public enum Urgency: String, Sendable, CaseIterable {
        case immediate
        case soon
        case ambient
    }

    @Generable
    public struct SalientObject: Sendable {
        public var label: String
        @Guide(.anyOf(["left", "center", "right"]))
        public var bearing: String
        @Guide(.range(0.0...1.0))
        public var confidence: Double
    }

    @Guide(description: "How urgent this scene is for the walker right now")
    public var urgency: Urgency

    @Guide(.maximumCount(4))
    public var salientObjects: [SalientObject]

    @Guide(description: "Single sentence the user will hear, max 12 words. Use 'I think' or 'I'm not sure if' when confidence is below 0.7.")
    public var narration: String

    @Guide(.range(0.0...1.0))
    public var confidence: Double

    public func asValue(timestamp: TimeInterval) -> SceneDescription {
        SceneDescription(
            urgency: Self.bridge(urgency),
            salientObjects: salientObjects.map {
                SceneDescription.SalientObject(
                    label: $0.label,
                    bearing: Bearing(rawValue: $0.bearing) ?? .center,
                    confidence: $0.confidence
                )
            },
            narration: narration,
            confidence: confidence,
            timestamp: timestamp
        )
    }

    private static func bridge(_ u: Urgency) -> SceneDescription.Urgency {
        switch u {
        case .immediate: return .immediate
        case .soon: return .soon
        case .ambient: return .ambient
        }
    }
}
