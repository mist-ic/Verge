import AVFoundation
import Foundation
import VergeCore

/// Speech output.
///
/// Voice selection by `.identifier` and persisted in @AppStorage, never by
/// language. The language-lookup regression in iOS 26 was returning the wrong
/// system default for users whose Accessibility voice was different from their
/// general language; selecting by identifier dodges it entirely. See
/// Apple Developer Forums thread 804648.
@MainActor
public final class SpeechSynth: NSObject, AVSpeechSynthesizerDelegate {

    private let synth = AVSpeechSynthesizer()

    public override init() {
        super.init()
        synth.delegate = self
        synth.usesApplicationAudioSession = true
        synth.mixToTelephonyUplink = false
    }

    public func speak(_ guidance: Guidance) {
        guard let text = guidance.speech, !text.isEmpty else { return }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = selectedVoice()
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.95
        utterance.pitchMultiplier = pitch(for: guidance.haptic)
        utterance.postUtteranceDelay = 0.15
        synth.speak(utterance)
    }

    public func cancel() {
        synth.stopSpeaking(at: .immediate)
    }

    private func pitch(for haptic: HapticCue?) -> Float {
        switch haptic {
        case .sharpTap: return 1.3
        case .softHeadsUp, .softDoubleTap: return 1.05
        case .continuousProximity, .none: return 1.0
        }
    }

    private func selectedVoice() -> AVSpeechSynthesisVoice? {
        if let stored = UserDefaults.standard.string(forKey: "verge.voiceIdentifier"),
           let voice = AVSpeechSynthesisVoice(identifier: stored) {
            return voice
        }
        return AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix("en") }
            .first(where: { $0.quality == .premium })
            ?? AVSpeechSynthesisVoice.speechVoices()
                .first(where: { $0.language.hasPrefix("en") })
    }
}
