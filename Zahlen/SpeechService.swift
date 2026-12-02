import Foundation
import AVFoundation

class SpeechService: NSObject, SpeechSynthesizing, AVSpeechSynthesizerDelegate {
    static let shared = SpeechService()
    private let synthesizer = AVSpeechSynthesizer()
    private let audioSessionCoordinator: AudioSessionCoordinating
    private var speechContinuation: CheckedContinuation<Void, Never>?
    private var activeUtterance: AVSpeechUtterance?
    
    init(audioSessionCoordinator: AudioSessionCoordinating = AudioSessionCoordinator.shared) {
        self.audioSessionCoordinator = audioSessionCoordinator
        super.init()
        self.synthesizer.delegate = self
    }
    
    func speak(_ text: String) {
        stopSpeaking()
        speakUtterance(text)
    }
    
    @MainActor
    func speakAndWait(_ text: String) async {
        guard !Task.isCancelled else { return }
        stopSpeaking()
        
        await withTaskCancellationHandler {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                if Task.isCancelled {
                    continuation.resume()
                    return
                }
                self.speechContinuation = continuation
                self.activeUtterance = self.speakUtterance(text)
            }
        } onCancel: {
            Task { @MainActor [weak self] in
                self?.stopSpeaking()
            }
        }
    }
    
    func stopSpeaking() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        finishActiveSpeech()
    }
    
    @discardableResult
    private func speakUtterance(_ text: String) -> AVSpeechUtterance {
        // Explicitly set category back to playback before speaking to fix routing issues
        // after VoiceRecognitionService disables .playAndRecord
        do {
            try audioSessionCoordinator.activatePlayback()
        } catch {
            print("SpeechService audio session error: \(error)")
        }
        
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "de-DE")
        utterance.rate = 0.45
        utterance.pitchMultiplier = 1.0
        
        synthesizer.speak(utterance)
        return utterance
    }
    
    private func finishActiveSpeech() {
        activeUtterance = nil
        let continuation = speechContinuation
        speechContinuation = nil
        continuation?.resume()
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        if utterance === activeUtterance {
            finishActiveSpeech()
        }
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        if utterance === activeUtterance {
            finishActiveSpeech()
        }
    }
}
