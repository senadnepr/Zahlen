import XCTest
@testable import Zahlen

final class TrainingViewModelTests: XCTestCase {
    func testHearingModeUsesInjectedGeneratorAndSpeechService() {
        let item = GeneratedItem(
            numericString: "42",
            targetText: "zweiundvierzig",
            type: .number(42)
        )
        let generator = NumberGeneratorMock(items: [item])
        let speech = SpeechSynthesizerMock()
        let voiceRecognition = VoiceRecognitionMock()
        
        let viewModel = TrainingViewModel(
            mode: .allNumbers,
            tasksPerSession: 10,
            direction: .hearing,
            generator: generator,
            speechService: speech,
            voiceRecognition: voiceRecognition
        )
        
        XCTAssertEqual(generator.generateCallCount, 1)
        XCTAssertEqual(speech.spokenTexts, ["zweiundvierzig"])
        XCTAssertEqual(viewModel.currentItem, item)
    }
    
    func testSpeakingModeDoesNotAutoSpeakOnInit() {
        let item = GeneratedItem(
            numericString: "19:45",
            targetText: "viertel vor acht",
            type: .time(hour: 19, minute: 45),
            timeStyle: .informal
        )
        let generator = NumberGeneratorMock(items: [item])
        let speech = SpeechSynthesizerMock()
        let voiceRecognition = VoiceRecognitionMock()
        
        _ = TrainingViewModel(
            mode: .time,
            tasksPerSession: 10,
            direction: .speaking,
            generator: generator,
            speechService: speech,
            voiceRecognition: voiceRecognition
        )
        
        XCTAssertEqual(generator.generateCallCount, 1)
        XCTAssertTrue(speech.spokenTexts.isEmpty)
    }
}

private final class NumberGeneratorMock: NumberGenerating {
    private var items: [GeneratedItem]
    private(set) var generateCallCount = 0
    
    init(items: [GeneratedItem]) {
        self.items = items
    }
    
    func generate(for mode: NumberMode) -> GeneratedItem {
        generateCallCount += 1
        return items.removeFirst()
    }
    
    func resetSession() {}
}

private final class SpeechSynthesizerMock: SpeechSynthesizing {
    private(set) var spokenTexts: [String] = []
    
    func speak(_ text: String) {
        spokenTexts.append(text)
    }
}

private final class VoiceRecognitionMock: VoiceRecognizing {
    func requestAuthorization(completion: @escaping (Bool) -> Void) {
        completion(true)
    }
    
    func startRecording(sessionContext: VoiceRecognitionService.SessionContext?) throws {}
    
    func stopRecording() {}
}
