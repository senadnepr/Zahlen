import Foundation
import SwiftUI

enum ResultState {
    case none
    case correct
    case wrong
}

class TrainingViewModel: ObservableObject {
    @Published var currentItem: GeneratedItem?
    @Published var userDigitsInput: String = ""
    /// In `.speaking` mode: what the user said (later: speech recognition). For now type here to test matching.
    @Published var userSpokenAnswer: String = ""
    @Published var resultState: ResultState = .none
    
    enum InputPreference {
        case digits
        case spoken
    }
    @Published var inputPreference: InputPreference = .digits
    
    let mode: NumberMode
    let direction: TrainingDirection
    let voiceRecognition: VoiceRecognizing
    private let generator: NumberGenerating
    private let speechService: SpeechSynthesizing
    let tasksPerSession: Int
    @Published var tasksCompleted = 0
    
    var isSessionComplete: Bool {
        tasksCompleted >= tasksPerSession
    }
    
    init(
        mode: NumberMode,
        tasksPerSession: Int,
        direction: TrainingDirection = .hearing,
        generator: NumberGenerating = NumberGenerator(),
        speechService: SpeechSynthesizing = SpeechService.shared,
        voiceRecognition: VoiceRecognizing = VoiceRecognitionService()
    ) {
        self.mode = mode
        self.tasksPerSession = tasksPerSession
        self.direction = direction
        self.generator = generator
        self.speechService = speechService
        self.voiceRecognition = voiceRecognition
        generateNext()
    }
    
    func generateNext() {
        if isSessionComplete {
            return
        }
        userDigitsInput = ""
        userSpokenAnswer = ""
        resultState = .none
        voiceRecognition.stopRecording()
        currentItem = generator.generate(for: mode)
        if direction == .hearing {
            speak()
        }
    }
    
    func speak() {
        guard let germanText = currentItem?.targetText else { return }
        speechService.speak(germanText)
    }
    
    func checkAnswer() {
        guard let currentItem = currentItem else { return }
        
        let validation = AnswerValidator.validate(
            item: currentItem,
            answer: UserAnswer(
                digits: userDigitsInput,
                spoken: userSpokenAnswer,
                direction: direction
            )
        )
        
        if let answerKind = validation.answerKind {
            switch answerKind {
            case .digits:
                inputPreference = .digits
            case .spoken:
                inputPreference = .spoken
            }
        }
        
        if validation.isCorrect {
            resultState = .correct
            tasksCompleted += 1
            triggerHaptic(success: true)
            
            // Auto advance
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                self?.generateNext()
            }
        } else {
            resultState = .wrong
            triggerHaptic(success: false)
        }
    }
    
    func repeatAudio() {
        guard direction == .hearing else { return }
        voiceRecognition.stopRecording()
        speak()
    }
    
    func advance() {
        // Called when user clicks "Weiter" after incorrect
        tasksCompleted += 1
        generateNext()
    }
    
    private func triggerHaptic(success: Bool) {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(success ? .success : .error)
    }
}
