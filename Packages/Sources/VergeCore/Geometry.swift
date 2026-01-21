import Foundation

/// Bearing relative to the walker's forward heading.
///
/// We deliberately compress to three buckets because that's what spatial audio
/// and spoken phrasing both need. Anything finer is information the user can't act on.
public enum Bearing: String, Sendable, Hashable, Codable, CaseIterable {
    case left
    case center
    case right
}

/// A single hazard the geometry loop has surfaced.
///
/// `distance` is meters along the ground plane to the closest depth point in the
/// sector. `confidence` is the LiDAR confidence level, not the model's self-report
/// (those are different things and conflating them was a bug in v0.3).
public struct HazardEvent: Sendable, Hashable, Codable {
    public enum Kind: String, Sendable, Hashable, Codable {
        case stepDown
        case stepUp
        case proximity
        case ledge
        case meshWall = "mesh.wall"
        case meshDoor = "mesh.door"
        case meshWindow = "mesh.window"
        case meshFloor = "mesh.floor"
    }

    public enum Urgency: String, Sendable, Hashable, Codable, Comparable {
        case ambient
        case soon
        case imminent

        public static func < (lhs: Urgency, rhs: Urgency) -> Bool {
            order(lhs) < order(rhs)
        }

        private static func order(_ u: Urgency) -> Int {
            switch u {
            case .ambient: return 0
            case .soon: return 1
            case .imminent: return 2
            }
        }
    }

    public enum Confidence: String, Sendable, Hashable, Codable {
        case low
        case medium
        case high
    }

    public let kind: Kind
    public let bearing: Bearing
    public let distance: Double
    public let confidence: Confidence
    public let urgency: Urgency
    public let timestamp: TimeInterval

    public init(
        kind: Kind,
        bearing: Bearing,
        distance: Double,
        confidence: Confidence,
        urgency: Urgency,
        timestamp: TimeInterval
    ) {
        self.kind = kind
        self.bearing = bearing
        self.distance = distance
        self.confidence = confidence
        self.urgency = urgency
        self.timestamp = timestamp
    }
}

/// A rolling window of recent hazards used by HonestyKit when cross-checking
/// a model's narration.
///
/// One second is the window we settled on after tuning against fixtures —
/// long enough for the slow loop to "see" a hazard the fast loop already raised,
/// short enough that yesterday's curb doesn't poison today's claim.
public struct HazardWindow: Sendable, Hashable {
    public let events: [HazardEvent]
    public let now: TimeInterval

    public init(events: [HazardEvent], now: TimeInterval) {
        self.events = events
        self.now = now
    }

    public var imminent: HazardEvent? {
        events.first { $0.urgency == .imminent }
    }

    public func recent(within seconds: TimeInterval) -> [HazardEvent] {
        events.filter { now - $0.timestamp <= seconds }
    }

    public func closest(in bearing: Bearing) -> HazardEvent? {
        events
            .filter { $0.bearing == bearing }
            .min { $0.distance < $1.distance }
    }
}
