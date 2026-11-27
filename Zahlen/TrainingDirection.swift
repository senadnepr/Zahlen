import Foundation

enum TrainingDirection: String, CaseIterable, Identifiable {
    /// Hear German (TTS), answer with digits / text.
    case hearing
    /// See digits on screen, answer by speaking (or type transcript while testing).
    case speaking
    
    var id: String { rawValue }
    
    var settingsTitle: String {
        switch self {
        case .hearing: return "Hören"
        case .speaking: return "Sprechen"
        }
    }
}
