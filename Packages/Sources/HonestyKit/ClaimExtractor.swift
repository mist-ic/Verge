import Foundation
import VergeCore

/// Pulls atomic claims out of a model narration.
///
/// Rule-based on purpose: the model already produced a constrained sentence
/// against a tight schema, so a regex pass over a controlled vocabulary is
/// reliable, fast, and unit-testable without an LLM in the loop. If the model
/// drifts off-vocabulary the extractor reports `[]` and HonestyScorer falls
/// through to the confidence check.
public enum ClaimExtractor {

    public static func extract(from description: SceneDescription) -> [Claim] {
        var claims: [Claim] = []
        let sentence = description.narration.lowercased()

        if Self.matches(sentence, any: clearPhrases) {
            claims.append(Claim(kind: .clear, sourceFragment: "clear"))
        }

        for phrase in stepDownPhrases where sentence.contains(phrase) {
            claims.append(Claim(
                kind: .stepDown,
                bearing: bearing(in: sentence),
                distance: distance(in: sentence),
                sourceFragment: phrase
            ))
        }

        for phrase in stepUpPhrases where sentence.contains(phrase) {
            claims.append(Claim(
                kind: .stepUp,
                bearing: bearing(in: sentence),
                distance: distance(in: sentence),
                sourceFragment: phrase
            ))
        }

        for phrase in obstaclePhrases where sentence.contains(phrase) {
            claims.append(Claim(
                kind: .obstacle,
                bearing: bearing(in: sentence),
                distance: distance(in: sentence),
                sourceFragment: phrase
            ))
        }

        if sentence.contains("door") || sentence.contains("doorway") {
            claims.append(Claim(
                kind: .door,
                bearing: bearing(in: sentence),
                distance: distance(in: sentence),
                sourceFragment: "door"
            ))
        }

        if sentence.contains("crossing") || sentence.contains("crosswalk") {
            claims.append(Claim(
                kind: .crossing,
                bearing: bearing(in: sentence),
                distance: distance(in: sentence),
                sourceFragment: "crosswalk"
            ))
        }

        if sentence.contains("wall") {
            claims.append(Claim(
                kind: .wall,
                bearing: bearing(in: sentence),
                distance: distance(in: sentence),
                sourceFragment: "wall"
            ))
        }

        return claims
    }

    private static let clearPhrases = ["clear", "nothing ahead", "path is open", "all clear"]
    private static let stepDownPhrases = ["step down", "drop off", "drop-off", "curb ahead", "ledge ahead"]
    private static let stepUpPhrases = ["step up", "step ahead", "step in front"]
    private static let obstaclePhrases = ["pole", "bollard", "post", "scooter", "bike", "person", "obstacle", "trash"]

    private static func matches(_ sentence: String, any phrases: [String]) -> Bool {
        phrases.contains { sentence.contains($0) }
    }

    private static func bearing(in sentence: String) -> Bearing? {
        if sentence.contains("your right") || sentence.contains("to the right") || sentence.contains("on the right") {
            return .right
        }
        if sentence.contains("your left") || sentence.contains("to the left") || sentence.contains("on the left") {
            return .left
        }
        if sentence.contains("ahead") || sentence.contains("in front") {
            return .center
        }
        return nil
    }

    private static func distance(in sentence: String) -> Double? {
        let pattern = #/(\d+(?:\.\d+)?)\s?(m|metre|meter|metres|meters)\b/#
        if let match = sentence.firstMatch(of: pattern),
           let value = Double(match.output.1) {
            return value
        }
        return nil
    }
}
