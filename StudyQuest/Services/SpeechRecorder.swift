import Foundation
import Speech
import AVFoundation

/// Live speech-to-text for the 60-second explain drill. On-device only by default, so recordings never
/// leave the phone. Apple's server recognition is used only when the user allows it in Settings
/// (`allowServerSpeechKey`) on a device that cannot transcribe on-device.
/// Audio is never saved; the transcript stays in memory for scoring and is not stored.
@MainActor
final class SpeechRecorder: ObservableObject {
    @Published var transcript = ""
    @Published private(set) var isRecording = false
    @Published private(set) var seconds = 0
    @Published var error: String?

    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var timer: Timer?
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))

    static let allowServerSpeechKey = "allowServerSpeech"
    private var allowServer: Bool { UserDefaults.standard.bool(forKey: Self.allowServerSpeechKey) }

    func requestPermissions() async -> Bool {
        let speechOK = await withCheckedContinuation { (c: CheckedContinuation<Bool, Never>) in
            SFSpeechRecognizer.requestAuthorization { c.resume(returning: $0 == .authorized) }
        }
        let micOK = await AVAudioApplication.requestRecordPermission()
        if !speechOK || !micOK {
            error = "Allow microphone and speech recognition in Settings, or type your answer instead."
        }
        return speechOK && micOK
    }

    func toggle() {
        if isRecording { stop() } else { Task { await start() } }
    }

    func start() async {
        guard await requestPermissions() else { return }
        guard let recognizer, recognizer.isAvailable else {
            error = "Speech recognition is not available right now. Type your answer instead."
            return
        }
        guard recognizer.supportsOnDeviceRecognition || allowServer else {
            error = "This iPhone cannot turn speech into text on-device. Type your answer, or allow Apple server speech in Settings."
            return
        }
        // Recording appends to what is already there, so typed text is never wiped.
        let kept = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            error = nil
            seconds = 0
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let req = SFSpeechAudioBufferRecognitionRequest()
            req.shouldReportPartialResults = true
            req.requiresOnDeviceRecognition = recognizer.supportsOnDeviceRecognition
            req.addsPunctuation = true
            request = req

            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            input.removeTap(onBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
                req.append(buffer)
            }
            engine.prepare()
            try engine.start()
            isRecording = true

            task = recognizer.recognitionTask(with: req) { [weak self] result, err in
                let text = result?.bestTranscription.formattedString
                let done = err != nil || (result?.isFinal ?? false)
                Task { @MainActor in
                    guard let self else { return }
                    if let text { self.transcript = kept.isEmpty ? text : kept + " " + text }
                    if done { self.stopAudio() }
                }
            }
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                Task { @MainActor in
                    guard let self, self.isRecording else { return }
                    self.seconds += 1
                    if self.seconds >= 90 { self.stop() }
                }
            }
        } catch {
            self.error = "Could not start recording: \(error.localizedDescription)"
            stopAudio()
        }
    }

    func stop() {
        request?.endAudio()
        stopAudio()
    }

    private func stopAudio() {
        timer?.invalidate()
        timer = nil
        if engine.isRunning {
            engine.stop()
            engine.inputNode.removeTap(onBus: 0)
        }
        task?.finish()
        task = nil
        request = nil
        isRecording = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
