import Foundation
import SwiftUI

final class SettingsManager: ObservableObject {
    @AppStorage("tasksPerSession") var tasksPerSession: Int = 10
    @AppStorage("trainingDirection") private var trainingDirectionRaw: String = TrainingDirection.hearing.rawValue
    @AppStorage("wortinselSpeechPauseSeconds") var wortinselSpeechPauseSeconds: Double = 1.5
    
    var trainingDirection: TrainingDirection {
        get { TrainingDirection(rawValue: trainingDirectionRaw) ?? .hearing }
        set { trainingDirectionRaw = newValue.rawValue }
    }
}
