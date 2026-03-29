import CoreHaptics
import Foundation
import VergeCore

/// One CHHapticEngine per session, one cached CHHapticPattern per cue.
///
/// Creating the pattern fresh each tap is expensive; reusing one player per
/// archetype takes the per-tap path down to under a millisecond.
@MainActor
public final class HapticPlayer {

    private var engine: CHHapticEngine?
    private var patterns: [HapticCue: CHHapticPattern] = [:]

    public init() {}

    public func prepare() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            let engine = try CHHapticEngine()
            engine.stoppedHandler = { [weak self] reason in
                Log.output.error("CHHapticEngine stopped: \(String(describing: reason), privacy: .public)")
                Task { @MainActor [weak self] in self?.prepare() }
            }
            engine.resetHandler = { [weak self] in
                Log.output.info("CHHapticEngine reset; rebuilding players")
                Task { @MainActor [weak self] in
                    try? self?.engine?.start()
                }
            }
            try engine.start()
            self.engine = engine
            for cue in HapticCue.allCases {
                patterns[cue] = try buildPattern(for: cue)
            }
        } catch {
            Log.output.error("CHHapticEngine init failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    public func play(_ cue: HapticCue) {
        guard let engine, let pattern = patterns[cue] else { return }
        do {
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            Log.output.error("Haptic play failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func buildPattern(for cue: HapticCue) throws -> CHHapticPattern {
        switch cue {
        case .sharpTap:
            let event = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0),
                ],
                relativeTime: 0
            )
            return try CHHapticPattern(events: [event], parameters: [])
        case .softHeadsUp:
            let event = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.4),
                ],
                relativeTime: 0
            )
            return try CHHapticPattern(events: [event], parameters: [])
        case .softDoubleTap:
            let first = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.7),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5),
                ],
                relativeTime: 0
            )
            let second = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.7),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5),
                ],
                relativeTime: 0.12
            )
            return try CHHapticPattern(events: [first, second], parameters: [])
        case .continuousProximity:
            let event = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.5),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.2),
                ],
                relativeTime: 0,
                duration: 0.5
            )
            return try CHHapticPattern(events: [event], parameters: [])
        }
    }
}
