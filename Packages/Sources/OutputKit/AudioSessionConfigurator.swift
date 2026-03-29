import AVFoundation
import Foundation
import VergeCore

/// Walking guidance is continuous output, not occasional prompts. Configure the
/// session as `.playback` + `.spokenAudio` + `.longFormAudio` so the user's
/// podcast pauses instead of ducking, and Verge isn't fighting other audio for
/// the same channel.
public enum AudioSessionConfigurator {

    public static func configure() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(
            .playback,
            mode: .spokenAudio,
            policy: .longFormAudio,
            options: []
        )
        try session.setActive(true, options: [])
        Log.output.info("AVAudioSession configured: playback / spokenAudio / longFormAudio")
    }

    public static func deactivate() {
        do {
            try AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
        } catch {
            Log.output.error("AVAudioSession deactivate failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}
