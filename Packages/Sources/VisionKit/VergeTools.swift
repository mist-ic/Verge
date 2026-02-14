import Foundation
import FoundationModels
import VergeCore

/// Tools given to the LanguageModelSession. The contract: the model prefers a
/// tool call to a guess for any factual claim. That's enforced by the
/// instructions; the schema is enforced by the @Generable nested Arguments.

public struct LocateNearestCrosswalkTool: Tool {
    public let name = "locateNearestCrosswalk"
    public let description = "Bearing and distance in meters to the closest crosswalk from the live ARKit map."

    @Generable
    public struct Arguments: Sendable {}

    @Generable
    public struct Result: Sendable {
        public var bearing: String
        public var distanceMeters: Double
        public var hasSignal: Bool
    }

    let provider: @Sendable () async -> Result?

    public init(provider: @escaping @Sendable () async -> Result?) {
        self.provider = provider
    }

    public func call(arguments _: Arguments) async throws -> ToolOutput {
        if let result = await provider() {
            return ToolOutput(result)
        }
        return ToolOutput("no crosswalk in view")
    }
}

public struct CheckTrafficSignalTool: Tool {
    public let name = "checkTrafficSignal"
    public let description = "Reports a pedestrian traffic signal state, if one is in view. Only returns a state when the model can verify the signal pixel via Vision; refuses otherwise."

    @Generable
    public struct Arguments: Sendable {}

    @Generable
    public enum State: String, Sendable, CaseIterable {
        case walk
        case dontWalk
        case flashing
        case unverified
    }

    let provider: @Sendable () async -> State

    public init(provider: @escaping @Sendable () async -> State) {
        self.provider = provider
    }

    public func call(arguments _: Arguments) async throws -> ToolOutput {
        let state = await provider()
        return ToolOutput(state.rawValue)
    }
}

/// The honesty audit. The model can call this with a candidate narration; it
/// gets back either "allow", "rewrite-with-hedge", or "abstain". Used by the
/// slow loop to defer-cancel before producing the response when the model
/// already knows it's reaching.
public struct HonestyAuditTool: Tool {
    public let name = "honestyAudit"
    public let description = "Given a candidate narration and the model's self-reported confidence, returns whether it's allowed to speak as-is, must hedge, or must abstain."

    @Generable
    public struct Arguments: Sendable {
        public var narration: String
        @Guide(.range(0.0...1.0))
        public var confidence: Double
    }

    @Generable
    public enum Verdict: String, Sendable, CaseIterable {
        case allow
        case rewriteWithHedge
        case abstain
    }

    public init() {}

    public func call(arguments: Arguments) async throws -> ToolOutput {
        let verdict: Verdict
        if arguments.confidence >= 0.7 {
            verdict = .allow
        } else if arguments.confidence >= 0.5 {
            verdict = .rewriteWithHedge
        } else {
            verdict = .abstain
        }
        return ToolOutput(verdict.rawValue)
    }
}
