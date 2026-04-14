import Foundation
import HonestyKit
import Observation
import OutputKit
import SensingKit
import SwiftUI
import UIKit
import VergeCore
import VisionKit

/// Wraps everything the views need. Held in @State on VergeApp and passed
/// through the SwiftUI environment.
///
/// Initializer DI: every service is constructed here, all dependencies are
/// visible in one file. swift-dependencies was considered and rejected — for a
/// project this size the test ergonomics aren't worth the extra concept.
@Observable
@MainActor
public final class AppDependencies {

    public let sensing: any SensingService
    public let vision: any VergeLanguageBackend
    public let honesty: HonestyScorer
    public let speech: SpeechSynth
    public let haptics: HapticPlayer
    public let dispatcher: OutputDispatcher
    public let spatial: SpatialNarrator?

    public var availability: BackendAvailability = .unavailable(.unknown)
    public var thermalState: VergeCore.ThermalState = .nominal
    public var policy: AbstentionPolicy = .default

    public init(
        sensing: any SensingService,
        vision: any VergeLanguageBackend,
        speech: SpeechSynth,
        haptics: HapticPlayer,
        spatial: SpatialNarrator?
    ) {
        self.sensing = sensing
        self.vision = vision
        self.speech = speech
        self.haptics = haptics
        self.spatial = spatial
        self.honesty = HonestyScorer(policy: .default)
        self.dispatcher = OutputDispatcher(speech: speech, spatial: spatial, haptics: haptics)
    }

    public static func live() -> AppDependencies {
        let sensing = ARSessionController()
        let vision = SceneDescriber()
        let speech = SpeechSynth()
        let haptics = HapticPlayer()
        let spatial = try? SpatialNarrator()
        return AppDependencies(
            sensing: sensing,
            vision: vision,
            speech: speech,
            haptics: haptics,
            spatial: spatial
        )
    }

    public func prepare() async throws {
        try AudioSessionConfigurator.configure()
        haptics.prepare()
        spatial?.startHeadTracking()
        await vision.prewarm()
        availability = await vision.availability
        observeThermalState()
    }

    private func observeThermalState() {
        let center = NotificationCenter.default
        Task { @MainActor [weak self] in
            for await _ in center.notifications(named: ProcessInfo.thermalStateDidChangeNotification).map({ _ in () }) {
                self?.thermalState = Self.bridge(ProcessInfo.processInfo.thermalState)
            }
        }
        thermalState = Self.bridge(ProcessInfo.processInfo.thermalState)
    }

    private static func bridge(_ state: ProcessInfo.ThermalState) -> VergeCore.ThermalState {
        switch state {
        case .nominal: return .nominal
        case .fair: return .fair
        case .serious: return .serious
        case .critical: return .critical
        @unknown default: return .fair
        }
    }
}
