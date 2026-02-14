import Foundation
import VergeCore

/// Abstraction over whatever language model is producing scene descriptions.
///
/// The default impl wraps Apple's on-device FoundationModels. Swapping in
/// PrivateCloudComputeLanguageModel (for stationary detailed-description mode)
/// or a research-only ClaudeLanguageModel is a one-line change in AppDependencies.
public protocol VergeLanguageBackend: Sendable {
    func describe(snapshot: VergeCore.SensorFrame, hazards: HazardWindow) async throws -> SceneDescription
    func prewarm() async
    var availability: BackendAvailability { get async }
}

public enum BackendAvailability: Sendable, Hashable {
    case available
    case unavailable(BackendUnavailableReason)
}

public enum BackendUnavailableReason: String, Sendable, Hashable {
    case deviceNotEligible
    case appleIntelligenceNotEnabled
    case modelNotReady
    case unsupportedLanguage
    case unknown
}
