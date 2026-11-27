import AVFoundation
import AVFAudio
import Foundation
import Speech

/// Live German speech-to-text for the speaking training mode. Uses `de-DE`; prefers **server** recognition when allowed (usually more accurate than on-device).
final class VoiceRecognitionService: NSObject, ObservableObject, VoiceRecognizing {
    
    /// Optional hints for the current exercise (mode + prompt). Does **not** pass the hidden German answer.
    struct SessionContext {
        let mode: NumberMode
        let item: GeneratedItem?
    }
    @Published private(set) var transcribedText: String = ""
    @Published private(set) var isRecording: Bool = false
    @Published private(set) var statusMessage: String?
    
    private let audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let speechRecognizer: SFSpeechRecognizer? = SFSpeechRecognizer(locale: Locale(identifier: "de-DE"))
    private let audioSessionCoordinator: AudioSessionCoordinating
    /// Suppresses error toast when the user stops recording (cancel often delivers an error).
    private var isStoppingIntentionally = false
    private var recognitionEpoch = 0
    
    init(audioSessionCoordinator: AudioSessionCoordinating = AudioSessionCoordinator.shared) {
        self.audioSessionCoordinator = audioSessionCoordinator
        super.init()
    }
    
    /// Ask for speech + microphone permission (call before first `startRecording`).
    func requestAuthorization(completion: @escaping (Bool) -> Void) {
        statusMessage = nil
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                guard let self else {
                    completion(false)
                    return
                }
                guard status == .authorized else {
                    self.statusMessage = "Spracherkennung in den Einstellungen erlauben."
                    completion(false)
                    return
                }
                AVAudioApplication.requestRecordPermission { granted in
                    DispatchQueue.main.async {
                        if granted {
                            completion(true)
                        } else {
                            self.statusMessage = "Mikrofon in den Einstellungen erlauben."
                            completion(false)
                        }
                    }
                }
            }
        }
    }
    
    func startRecording(sessionContext: SessionContext? = nil) throws {
        guard let speechRecognizer, speechRecognizer.isAvailable else {
            statusMessage = "Spracherkennung (de-DE) ist gerade nicht verfügbar."
            throw VoiceRecognitionError.recognizerUnavailable
        }
        
        stopRecordingInternal()
        recognitionEpoch &+= 1
        let epoch = recognitionEpoch
        transcribedText = ""
        statusMessage = nil
        isStoppingIntentionally = false
        
        try audioSessionCoordinator.activateRecording()
        
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest else { throw VoiceRecognitionError.setupFailed }
        recognitionRequest.shouldReportPartialResults = true
        recognitionRequest.requiresOnDeviceRecognition = false
        recognitionRequest.addsPunctuation = false
        
        if let sessionContext {
            let phrases = GermanSpeechContextVocabulary.contextualPhrases(mode: sessionContext.mode, item: sessionContext.item)
            if !phrases.isEmpty {
                recognitionRequest.contextualStrings = phrases
            }
        }
        
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        inputNode.removeTap(onBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 2048, format: recordingFormat) { [weak recognitionRequest] buffer, _ in
            recognitionRequest?.append(buffer)
        }
        
        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            inputNode.removeTap(onBus: 0)
            try? audioSessionCoordinator.deactivate()
            statusMessage = error.localizedDescription
            throw error
        }
        
        isRecording = true
        
        recognitionTask = speechRecognizer.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            DispatchQueue.main.async {
                guard let self, epoch == self.recognitionEpoch else { return }
                if let result {
                    self.transcribedText = result.bestTranscription.formattedString
                }
                guard let error else { return }
                if self.isStoppingIntentionally {
                    self.isStoppingIntentionally = false
                    return
                }
                self.statusMessage = error.localizedDescription
                self.stopRecordingInternal()
            }
        }
    }
    
    /// Ends capture and recognition (safe to call repeatedly).
    func stopRecording() {
        isStoppingIntentionally = true
        stopRecordingInternal()
    }
    
    private func stopRecordingInternal() {
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        
        recognitionTask?.cancel()
        recognitionTask = nil
        
        if audioEngine.isRunning {
            audioEngine.stop()
        }
        audioEngine.inputNode.removeTap(onBus: 0)
        
        isRecording = false
        
        try? audioSessionCoordinator.deactivate()
    }
    
    enum VoiceRecognitionError: Error {
        case recognizerUnavailable
        case setupFailed
    }
}
