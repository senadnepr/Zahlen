import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: SettingsManager
    
    var body: some View {
        Form {
            Section(header: Text("Trainingsmodus"), footer: Text("Sprechen: Zahl auf dem Bildschirm, Antwort per Stimme oder als Ziffern.")) {
                Picker("Richtung", selection: $settings.trainingDirection) {
                    Text("Hören").tag(TrainingDirection.hearing)
                    Text("Sprechen").tag(TrainingDirection.speaking)
                }
                .pickerStyle(.segmented)
            }
            
            Section(header: Text("Anzahl der Aufgaben")) {
                Picker("Aufgaben pro Sitzung", selection: $settings.tasksPerSession) {
                    Text("10").tag(10)
                    Text("20").tag(20)
                    Text("50").tag(50)
                }
                .pickerStyle(.segmented)
            }
            
            Section(header: Text("Wortinseln")) {
                Stepper(value: $settings.wortinselSpeechPauseSeconds, in: 0.5...5.0, step: 0.5) {
                    Text("Pause: \(settings.wortinselSpeechPauseSeconds, specifier: "%.1f") s")
                }
            }
        }
        .navigationTitle("Einstellungen")
    }
}
