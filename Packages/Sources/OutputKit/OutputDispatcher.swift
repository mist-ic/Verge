import Foundation
import VergeCore

/// Receives Guidance values and routes each piece to the appropriate channel.
///
/// Speech is the only single-channel resource: a new utterance interrupts the
/// previous one only when the new one is more urgent. The previous tap-tap-tap
/// version produced overlapping speech in v0.3 demos; this single-routing
/// version is what shipped after the rewrite in March.
@MainActor
public final class OutputDispatcher {

    private let speech: SpeechSynth
    private let spatial: SpatialNarrator?
    private let haptics: HapticPlayer
    private var lastSpokenUrgency: HapticCue?

    public init(speech: SpeechSynth, spatial: SpatialNarrator?, haptics: HapticPlayer) {
        self.speech = speech
        self.spatial = spatial
        self.haptics = haptics
    }

    public func dispatch(_ guidance: Guidance) {
        if let cue = guidance.haptic {
            haptics.play(cue)
        }

        if let cue = guidance.spatial, let haptic = guidance.haptic {
            spatial?.play(cue, haptic: haptic)
        }

        if let text = guidance.speech, !text.isEmpty {
            if shouldInterrupt(for: guidance.haptic) {
                speech.cancel()
            }
            speech.speak(guidance)
            lastSpokenUrgency = guidance.haptic
        }
    }

    private func shouldInterrupt(for incoming: HapticCue?) -> Bool {
        guard let incoming else { return false }
        guard let previous = lastSpokenUrgency else { return false }
        return incoming.priority > previous.priority
    }
}

private extension HapticCue {
    var priority: Int {
        switch self {
        case .sharpTap: return 3
        case .softDoubleTap: return 2
        case .softHeadsUp: return 1
        case .continuousProximity: return 0
        }
    }
}
