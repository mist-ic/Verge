import ARKit
import Foundation

/// First sketch of the honesty layer.
///
/// Given a candidate scene description (just a string, hand-fed for now) and the
/// current mesh map, parse atomic claims and check each against the geometry.
/// Returns a verdict the caller can use to decide whether to speak.
///
/// Limitations everyone knows about and that's fine for a prototype:
///   - The "description" today is hardcoded into the test entrypoint. There is
///     no on-device language model on Vision Pro to generate it.
///   - The parser is regex-shaped and only knows a narrow vocabulary.
///   - "Clear" verifies against the navigator's forward cone; everything else
///     verifies against the dominant classification of the nearest matching
///     mesh anchor.
///
/// The point of writing this now is to prove that the verification step works
/// independently of the language model. When a real model arrives, we drop it
/// behind this verifier.
public enum HonestyDraft {

    public enum Verdict: String, Sendable {
        case allow
        case rewriteAsUnsure
        case abstain
    }

    public struct Claim: Sendable, Hashable {
        public enum Kind: String, Sendable { case clear, wall, door, window, seat }
        public let kind: Kind
        public let bearing: SpatialNavigator.Bearing?
    }

    public static func evaluate(
        description: String,
        mesh: [MeshAnchor],
        navigator: SpatialNavigator,
        headTransform: simd_float4x4
    ) -> Verdict {
        let claims = parse(description)
        guard !claims.isEmpty else { return .abstain }

        let hits = navigator.scan(mesh: mesh, headTransform: headTransform)

        for claim in claims {
            switch claim.kind {
            case .clear:
                if hits.values.contains(where: { $0.classification != .floor }) {
                    return .abstain
                }
            case .wall:
                if !hits.contains(where: matches(claim: claim, classification: .wall)) {
                    return .rewriteAsUnsure
                }
            case .door:
                if !hits.contains(where: matches(claim: claim, classification: .door)) {
                    return .rewriteAsUnsure
                }
            case .window:
                if !hits.contains(where: matches(claim: claim, classification: .window)) {
                    return .rewriteAsUnsure
                }
            case .seat:
                if !hits.contains(where: matches(claim: claim, classification: .seat)) {
                    return .rewriteAsUnsure
                }
            }
        }
        return .allow
    }

    private static func matches(
        claim: Claim,
        classification: MeshAnchor.MeshClassification
    ) -> (SpatialNavigator.Bearing, SpatialNavigator.Hit) -> Bool {
        return { bearing, hit in
            guard hit.classification == classification else { return false }
            guard let claimBearing = claim.bearing else { return true }
            return claimBearing == bearing
        }
    }

    static func parse(_ description: String) -> [Claim] {
        let lowered = description.lowercased()
        var claims: [Claim] = []
        if lowered.contains("clear") || lowered.contains("nothing ahead") {
            claims.append(Claim(kind: .clear, bearing: nil))
        }
        if lowered.contains("wall") {
            claims.append(Claim(kind: .wall, bearing: bearing(in: lowered)))
        }
        if lowered.contains("door") {
            claims.append(Claim(kind: .door, bearing: bearing(in: lowered)))
        }
        if lowered.contains("window") {
            claims.append(Claim(kind: .window, bearing: bearing(in: lowered)))
        }
        if lowered.contains("chair") || lowered.contains("seat") {
            claims.append(Claim(kind: .seat, bearing: bearing(in: lowered)))
        }
        return claims
    }

    private static func bearing(in lowered: String) -> SpatialNavigator.Bearing? {
        if lowered.contains("your right") || lowered.contains("on the right") { return .right }
        if lowered.contains("your left") || lowered.contains("on the left") { return .left }
        if lowered.contains("ahead") || lowered.contains("in front") { return .center }
        return nil
    }
}
