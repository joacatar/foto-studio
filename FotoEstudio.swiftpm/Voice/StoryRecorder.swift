import AVFoundation
import Speech

/// Talk-to-caption: the kid tells the story of her photo and it becomes text.
/// Uses Apple's speech recognition on the iPad itself when available (no internet needed).
@MainActor
final class StoryRecorder: ObservableObject {
    @Published private(set) var transcript = ""
    @Published private(set) var isRecording = false
    @Published private(set) var problem: Problem?

    enum Problem { case noPermission, notAvailable, audio }

    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var autoStop: Task<Void, Never>?
    private var stopRequested = false
    private var audioFile: AVAudioFile?
    private var recordingURL: URL?

    /// Called with the final text after recording stops.
    var onFinished: ((String) -> Void)?

    private func permissionsGranted() async -> Bool {
        let speech = await withCheckedContinuation { (c: CheckedContinuation<SFSpeechRecognizerAuthorizationStatus, Never>) in
            SFSpeechRecognizer.requestAuthorization { c.resume(returning: $0) }
        }
        guard speech == .authorized else { return false }
        return await AVAudioApplication.requestRecordPermission()
    }

    private func recognizer(for language: AppLanguage) -> SFSpeechRecognizer? {
        let ids = language == .es ? ["es-US", "es-MX", "es-ES"] : ["en-US"]
        for id in ids {
            if let r = SFSpeechRecognizer(locale: Locale(identifier: id)), r.isAvailable { return r }
        }
        return nil
    }

    /// Starts listening. `audioURL`: where to also save the recording ("Mi voz").
    func start(language: AppLanguage, audioURL: URL?) async {
        guard !isRecording else { return }
        problem = nil
        stopRequested = false
        Speaker.shared.stop()
        AudioPlayback.shared.stop()

        guard await permissionsGranted() else { problem = .noPermission; return }
        // the kid already let go of the button while the permission question was showing.
        guard !stopRequested else { return }
        guard let recognizer = recognizer(for: language) else { problem = .notAvailable; return }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .duckOthers])
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            request.addsPunctuation = true
            if recognizer.supportsOnDeviceRecognition {
                request.requiresOnDeviceRecognition = true
            }
            self.request = request

            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            if let audioURL { try? FileManager.default.removeItem(at: audioURL) }
            let file: AVAudioFile? = audioURL.flatMap { try? AVAudioFile(forWriting: $0, settings: format.settings) }
            audioFile = file
            recordingURL = file == nil ? nil : audioURL
            input.removeTap(onBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
                request.append(buffer)
                try? file?.write(from: buffer)
            }
            engine.prepare()
            try engine.start()
        } catch {
            problem = .audio
            cleanUp()
            return
        }

        transcript = ""
        isRecording = true

        task = recognizer.recognitionTask(with: request!) { [weak self] result, error in
            let text = result?.bestTranscription.formattedString
            let done = error != nil || (result?.isFinal ?? false)
            Task { @MainActor in
                guard let self else { return }
                if let text { self.transcript = text }
                if done { self.finish() }
            }
        }

        // Little stories only: stop by itself after 45 seconds.
        autoStop = Task { [weak self] in
            try? await Task.sleep(for: .seconds(45))
            if !Task.isCancelled { self?.stop() }
        }
    }

    /// the kid taps the microphone again. The last words arrive a moment later.
    func stop() {
        guard isRecording else { stopRequested = true; return }
        autoStop?.cancel()
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        isRecording = false
        // If the recognizer doesn't send a final result soon, finish with what we have.
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            self?.finish()
        }
    }

    private func finish() {
        guard task != nil || request != nil else { return }
        let text = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        let recorded = recordingURL
        recordingURL = nil
        cleanUp()
        // Make "Mi voz" loud: the microphone records quietly, so raise it to full volume.
        if let recorded {
            Task.detached(priority: .userInitiated) {
                // Give the recorder a moment to close the file.
                try? await Task.sleep(for: .milliseconds(400))
                AudioLevels.normalize(recorded)
            }
        }
        onFinished?(text)
    }

    private func cleanUp() {
        autoStop?.cancel()
        if engine.isRunning {
            engine.stop()
            engine.inputNode.removeTap(onBus: 0)
        }
        task?.cancel()
        task = nil
        request = nil
        audioFile = nil
        isRecording = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}

/// Raises a quiet recording so its loudest moment is near full volume.
enum AudioLevels {
    static func normalize(_ url: URL) {
        guard let input = try? AVAudioFile(forReading: url),
              input.length > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: input.processingFormat, frameCapacity: AVAudioFrameCount(input.length)),
              (try? input.read(into: buffer)) != nil,
              let channels = buffer.floatChannelData else { return }
        let frames = Int(buffer.frameLength)
        let count = Int(buffer.format.channelCount)
        var peak: Float = 0
        for c in 0..<count {
            for i in 0..<frames { peak = max(peak, abs(channels[c][i])) }
        }
        guard peak > 0.0005 else { return }
        let gain = min(0.95 / peak, 24)
        guard gain > 1.1 else { return }
        for c in 0..<count {
            for i in 0..<frames { channels[c][i] *= gain }
        }
        let temp = url.deletingLastPathComponent().appendingPathComponent("\(UUID().uuidString).caf")
        guard write(buffer, to: temp, like: input) else {
            try? FileManager.default.removeItem(at: temp)
            return
        }
        _ = try? FileManager.default.replaceItemAt(url, withItemAt: temp)
    }

    /// Writes in its own scope so the file is closed before it replaces the original.
    private static func write(_ buffer: AVAudioPCMBuffer, to url: URL, like input: AVAudioFile) -> Bool {
        guard let output = try? AVAudioFile(forWriting: url, settings: input.fileFormat.settings,
                                            commonFormat: input.processingFormat.commonFormat,
                                            interleaved: input.processingFormat.isInterleaved) else { return false }
        return (try? output.write(from: buffer)) != nil
    }
}

/// Plays back the kid's own recorded voice ("Mi voz").
final class AudioPlayback {
    static let shared = AudioPlayback()
    private var player: AVAudioPlayer?

    func play(_ url: URL) {
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        Speaker.shared.stop()
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default)
        try? session.setActive(true)
        player = try? AVAudioPlayer(contentsOf: url)
        player?.volume = 1
        player?.play()
    }

    func stop() {
        player?.stop()
    }
}
