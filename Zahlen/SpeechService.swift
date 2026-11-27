import Foundation
import AVFoundation

class SpeechService: SpeechSynthesizing {
    static let shared = SpeechService()
    private let synthesizer = AVSpeechSynthesizer()
    private let audioSessionCoordinator: AudioSessionCoordinating
    
    init(audioSessionCoordinator: AudioSessionCoordinating = AudioSessionCoordinator.shared) {
        self.audioSessionCoordinator = audioSessionCoordinator
        // Prepare synthesizer
    }
    
    func speak(_ text: String) {
        // Cancel any ongoing speech
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        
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
    }
}
