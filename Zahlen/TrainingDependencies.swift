import Foundation

protocol NumberGenerating {
    func generate(for mode: NumberMode) -> GeneratedItem
    func resetSession()
}

protocol SpeechSynthesizing: AnyObject {
    func speak(_ text: String)
}

protocol VoiceRecognizing: AnyObject {
    func requestAuthorization(completion: @escaping (Bool) -> Void)
    func startRecording(sessionContext: VoiceRecognitionService.SessionContext?) throws
    func stopRecording()
}

protocol AudioSessionCoordinating: AnyObject {
    func activatePlayback() throws
    func activateRecording() throws
    func deactivate() throws
}
