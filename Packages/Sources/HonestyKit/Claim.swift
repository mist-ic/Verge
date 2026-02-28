import Foundation
import VergeCore

/// A factual claim extracted from a narration sentence.
///
/// The model sentence "step down on your right" parses to two claims: that there's
/// a step (kind = .stepDown) and that it's on the right (bearing = .right). We
/// extract claims so the honesty check can run claim-by-claim instead of trying
/// to grade a whole sentence at once.
public struct Claim: Sendable, Hashable {
    public enum Kind: String, Sendable, Hashable {
        case clear
        case stepDown
        case stepUp
        case obstacle
        case door
        case wall
        case crossing
    }

    public let kind: Kind
    public let bearing: Bearing?
    public let distance: Double?
    public let sourceFragment: String

    public init(
        kind: Kind,
        bearing: Bearing? = nil,
        distance: Double? = nil,
        sourceFragment: String
    ) {
        self.kind = kind
        self.bearing = bearing
        self.distance = distance
        self.sourceFragment = sourceFragment
    }
}

public enum AgreementResult: String, Sendable, Hashable {
    case confirmed
    case contradicted
    case unsupported
    case irrelevant
}
