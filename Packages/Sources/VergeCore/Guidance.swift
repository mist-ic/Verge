import Foundation

/// The output of HonestyKit. The only type the output layer reads.
///
/// Every field is optional because abstention is a real, common output:
/// a Guidance with no speech, no spatial cue, and no haptic is a valid "say nothing."
/// `rationale` is always populated so the debug recorder can log *why*.
public struct Guidance: Sendable, Hashable, Codable {
    public let speech: String?
    public let spatial: SpatialCue?
    public let haptic: HapticCue?
    public let rationale: String
    public let timestamp: TimeInterval

    public init(
        speech: String? = nil,
        spatial: SpatialCue? = nil,
        haptic: HapticCue? = nil,
        rationale: String,
        timestamp: TimeInterval
    ) {
        self.speech = speech
        self.spatial = spatial
        self.haptic = haptic
        self.rationale = rationale
        self.timestamp = timestamp
    }

    public static func silent(rationale: String, at t: TimeInterval) -> Guidance {
        Guidance(rationale: rationale, timestamp: t)
    }
}

public struct SpatialCue: Sendable, Hashable, Codable {
    public let bearing: Bearing
    public let distance: Double
    public let intensity: Double

    public init(bearing: Bearing, distance: Double, intensity: Double) {
        self.bearing = bearing
        self.distance = distance
        self.intensity = intensity
    }
}

public enum HapticCue: String, Sendable, Hashable, Codable, CaseIterable {
    case sharpTap
    case softHeadsUp
    case softDoubleTap
    case continuousProximity
}
