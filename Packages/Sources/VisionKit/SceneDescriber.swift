import Foundation
import FoundationModels
import VergeCore

/// Wraps a long-lived LanguageModelSession and produces SceneDescription values.
///
/// One session per walking trip. Reusing the session preserves the KV cache,
/// which matters a lot for latency on the on-device model (first response
/// 600-800ms, subsequent 200-300ms once warm).
///
/// When the transcript grows past about 60 seconds of turns we condense it
/// in place. The naive approach (build a new session per turn) was tested in
/// February and was 4-5x slower because every turn paid the cold-start cost.
@VisionActor
public final class SceneDescriber: VergeLanguageBackend {

    private var session: LanguageModelSession
    private let baseInstructions: String
    private let tools: [any Tool]
    private var lastDescribedAt: TimeInterval = 0
    private let minInterval: TimeInterval = 0.25

    public init(
        crosswalkProvider: @escaping @Sendable () async -> LocateNearestCrosswalkTool.Result? = { nil },
        signalProvider: @escaping @Sendable () async -> CheckTrafficSignalTool.State = { .unverified }
    ) {
        self.baseInstructions = VergeInstructions.walking
        self.tools = [
            LocateNearestCrosswalkTool(provider: crosswalkProvider),
            CheckTrafficSignalTool(provider: signalProvider),
            HonestyAuditTool(),
        ]
        self.session = LanguageModelSession(
            tools: tools,
            instructions: baseInstructions
        )
    }

    public var availability: BackendAvailability {
        get async {
            switch SystemLanguageModel.default.availability {
            case .available:
                return .available
            case .unavailable(.deviceNotEligible):
                return .unavailable(.deviceNotEligible)
            case .unavailable(.appleIntelligenceNotEnabled):
                return .unavailable(.appleIntelligenceNotEnabled)
            case .unavailable(.modelNotReady):
                return .unavailable(.modelNotReady)
            @unknown default:
                return .unavailable(.unknown)
            }
        }
    }

    public func prewarm() async {
        session.prewarm()
    }

    public func describe(snapshot: VergeCore.SensorFrame, hazards: HazardWindow) async throws -> SceneDescription {
        let elapsedSinceLast = snapshot.timestamp - lastDescribedAt
        guard elapsedSinceLast >= minInterval else {
            throw DescribeError.throttled
        }

        do {
            let response = try await call(snapshot: snapshot, hazards: hazards)
            lastDescribedAt = snapshot.timestamp
            return response.asValue(timestamp: snapshot.timestamp)
        } catch let error as LanguageModelSession.GenerationError {
            switch error {
            case .exceededContextWindowSize:
                await rotateSession()
                let retry = try await call(snapshot: snapshot, hazards: hazards)
                lastDescribedAt = snapshot.timestamp
                return retry.asValue(timestamp: snapshot.timestamp)
            default:
                throw error
            }
        }
    }

    public enum DescribeError: Error, Sendable {
        case throttled
    }

    private func call(snapshot: VergeCore.SensorFrame, hazards: HazardWindow) async throws -> GenerableSceneDescription {
        let hazardSummary = Self.summarize(hazards: hazards)
        let userPrompt = """
        Most recent hazard signals: \(hazardSummary)

        Describe in 12 words or fewer anything the walker MUST know about in the next \
        five seconds. If unsure, hedge and lower confidence.
        """

        let options: GenerationOptions = .walking

        if #available(iOS 26.4, *) {
            return try await session.respond(
                generating: GenerableSceneDescription.self,
                options: options
            ) {
                Attachment(snapshot.capturedImage)
                userPrompt
            }.content
        } else {
            return try await session.respond(
                to: userPrompt + "\n\n(Vision input unavailable on this build; reason about hazards only.)",
                generating: GenerableSceneDescription.self,
                options: options
            ).content
        }
    }

    private func rotateSession() async {
        let now = Date().timeIntervalSinceReferenceDate
        let cutoff = now - 60
        let kept = session.transcript.entries.filter { entry in
            entry.timestamp.timeIntervalSinceReferenceDate >= cutoff
        }
        let condensed = Transcript(entries: kept)
        session = LanguageModelSession(
            transcript: condensed,
            tools: tools,
            instructions: baseInstructions
        )
        Log.vision.info("Rotated LanguageModelSession; \(self.session.transcript.entries.count) entries kept")
    }

    private static func summarize(hazards: HazardWindow) -> String {
        guard !hazards.events.isEmpty else { return "none" }
        return hazards.events.prefix(4).map { ev in
            "\(ev.kind.rawValue) \(ev.bearing.rawValue) at \(String(format: "%.1fm", ev.distance))"
        }.joined(separator: ", ")
    }
}

extension GenerationOptions {
    public static let walking = GenerationOptions(
        sampling: .greedy,
        temperature: 0.2,
        maximumResponseTokens: 80
    )

    public static let honestyAudit = GenerationOptions(
        sampling: .greedy,
        temperature: 0.4,
        maximumResponseTokens: 200
    )
}
