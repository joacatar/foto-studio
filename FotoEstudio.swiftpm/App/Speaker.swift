import AVFoundation

/// Reads button names and captions out loud, so young kids can use the app with voice guidance.
/// Uses the most natural voice installed on the iPad (Premium > Enhanced > basic),
/// or the one a grown-up chose in the Zona de papás.
final class Speaker {
    static let shared = Speaker()
    private let synth = AVSpeechSynthesizer()

    func say(_ text: String, language: AppLanguage) {
        guard !text.isEmpty else { return }
        let session = AVAudioSession.sharedInstance()
        // After recording, the session may still be in record mode; switch back so the speaker is loud.
        if session.category != .playback {
            try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        }
        try? session.setActive(true)
        synth.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = Self.voice(for: language)
        // Natural speed and pitch: changing the pitch is what made it sound robotic.
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.92
        utterance.pitchMultiplier = 1.0
        utterance.prefersAssistiveTechnologySettings = false
        synth.speak(utterance)
    }

    func stop() {
        synth.stopSpeaking(at: .immediate)
    }

    // MARK: Choosing the voice

    private static func chosenKey(_ language: AppLanguage) -> String { "voice-\(language.rawValue)" }

    /// The voice a grown-up picked, if any.
    static func chosenVoiceID(_ language: AppLanguage) -> String? {
        UserDefaults.standard.string(forKey: chosenKey(language))
    }

    static func setChosenVoiceID(_ id: String?, for language: AppLanguage) {
        UserDefaults.standard.set(id, forKey: chosenKey(language))
    }

    /// Installed voices for the language, best first.
    static func voices(for language: AppLanguage) -> [AVSpeechSynthesisVoice] {
        let prefix = language == .es ? "es" : "en"
        let preferredRegions = language == .es ? ["es-MX", "es-US", "es-ES"] : ["en-US", "en-GB", "en-AU"]
        // Novelty voices (Eloquence, Bells, Bubbles…) sound odd for a child's app.
        let novelty: Set<String> = ["Albert", "Bad News", "Bahh", "Bells", "Boing", "Bubbles", "Cellos",
                                    "Good News", "Jester", "Organ", "Superstar", "Trinoids", "Whisper",
                                    "Wobble", "Zarvox", "Eddy", "Flo", "Grandma", "Grandpa", "Reed",
                                    "Rocko", "Sandy", "Shelley", "Fred", "Junior", "Kathy", "Ralph"]
        return AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix(prefix) && !novelty.contains($0.name) }
            .sorted { a, b in
                if a.quality != b.quality { return a.quality.rawValue > b.quality.rawValue }
                let ra = preferredRegions.firstIndex(of: a.language) ?? 99
                let rb = preferredRegions.firstIndex(of: b.language) ?? 99
                return ra < rb
            }
    }

    static func voice(for language: AppLanguage) -> AVSpeechSynthesisVoice? {
        if let id = chosenVoiceID(language), let v = AVSpeechSynthesisVoice(identifier: id) { return v }
        return voices(for: language).first ?? AVSpeechSynthesisVoice(language: language == .es ? "es-MX" : "en-US")
    }

    static func qualityLabel(_ v: AVSpeechSynthesisVoice, _ language: AppLanguage) -> String {
        switch v.quality {
        case .premium: return language == .es ? "Premium" : "Premium"
        case .enhanced: return language == .es ? "Mejorada" : "Enhanced"
        default: return language == .es ? "Básica" : "Basic"
        }
    }
}
