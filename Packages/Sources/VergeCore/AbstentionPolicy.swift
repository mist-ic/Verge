import Foundation

/// Knobs for the speak-vs-abstain decision.
///
/// Defaults were tuned against the v0.4 fixture set (102 captured walking turns).
/// They are conservative: when in doubt, stay quiet or hedge. We accept that
/// Verge will sometimes have less to say than a less honest app would.
public struct AbstentionPolicy: Sendable, Hashable, Codable {
    /// Below this self-reported confidence, the model must use a hedge phrase
    /// ("I think", "I'm not sure") or HonestyKit rewrites the narration.
    public var hedgeFloor: Double

    /// Below this, the narration is replaced entirely with "I'm not sure what's
    /// ahead. Slow down."
    public var abstentionFloor: Double

    /// How far back in time we look for hazards when checking model claims.
    /// 1.0s matches the slow-loop cadence; anything older is unrelated.
    public var hazardLookback: TimeInterval

    /// If true, ambient scenes get narrated. Default false: silence is preferable.
    public var verboseMode: Bool

    public init(
        hedgeFloor: Double = 0.7,
        abstentionFloor: Double = 0.5,
        hazardLookback: TimeInterval = 1.0,
        verboseMode: Bool = false
    ) {
        self.hedgeFloor = hedgeFloor
        self.abstentionFloor = abstentionFloor
        self.hazardLookback = hazardLookback
        self.verboseMode = verboseMode
    }

    public static let `default` = AbstentionPolicy()

    /// Used by integration tests and the DebugRecorder replay path to force
    /// every claim through every check regardless of urgency.
    public static let strict = AbstentionPolicy(
        hedgeFloor: 0.9,
        abstentionFloor: 0.7,
        hazardLookback: 2.0,
        verboseMode: false
    )
}
