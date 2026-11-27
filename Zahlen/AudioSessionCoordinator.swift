import AVFoundation
import Foundation

final class AudioSessionCoordinator: AudioSessionCoordinating {
    static let shared = AudioSessionCoordinator()
    
    private let audioSession: AVAudioSession
    
    init(audioSession: AVAudioSession = .sharedInstance()) {
        self.audioSession = audioSession
    }
    
    func activatePlayback() throws {
        try audioSession.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try audioSession.setActive(true)
    }
    
    func activateRecording() throws {
        try audioSession.setCategory(
            .playAndRecord,
            mode: .spokenAudio,
            options: [.duckOthers, .defaultToSpeaker, .allowBluetooth, .allowBluetoothA2DP]
        )
        try? audioSession.setPreferredSampleRate(48_000)
        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
    }
    
    func deactivate() throws {
        try audioSession.setActive(false, options: .notifyOthersOnDeactivation)
    }
}
