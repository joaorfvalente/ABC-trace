import AVFoundation
import Foundation

/// Plays praise sounds and success chimes.
/// Sounds are loaded from `LetterTracer/Resources/Sounds/`.
/// If a file is absent (expected during development), the call is silently ignored.
final class SoundManager {

    static let shared = SoundManager()

    private var player: AVAudioPlayer?
    private(set) var isSoundEnabled: Bool = true

    private init() {
        configureAudioSession()
    }

    // MARK: - Configuration

    func configure(soundEnabled: Bool) {
        isSoundEnabled = soundEnabled
    }

    // MARK: - Playback

    /// Plays a language-appropriate praise phrase.
    func playPraise(for language: AppLanguage) {
        guard isSoundEnabled else { return }
        let name = language == .portuguese ? "muito_bem" : "well_done"
        play(named: name)
    }

    /// Plays a short success chime.
    func playSuccess() {
        guard isSoundEnabled else { return }
        play(named: "success_chime")
    }

    // MARK: - Private

    private func play(named name: String) {
        // Try mp3 first, then m4a, then wav.
        let extensions = ["mp3", "m4a", "wav"]
        for ext in extensions {
            if let url = Bundle.main.url(forResource: name, withExtension: ext) {
                do {
                    player = try AVAudioPlayer(contentsOf: url)
                    player?.play()
                } catch {
                    print("[SoundManager] Error playing \(name).\(ext): \(error)")
                }
                return
            }
        }
        // Sound file not found — silently ignored in development builds.
    }

    private func configureAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("[SoundManager] Audio session setup failed: \(error)")
        }
    }
}
