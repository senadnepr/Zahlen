import SwiftUI

struct HomeView: View {
    let modes: [NumberMode] = NumberMode.allCases
    @StateObject private var settings = SettingsManager()
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(modes) { mode in
                        NavigationLink(value: mode) {
                            Text(mode.rawValue)
                                .font(.headline)
                                .padding(.vertical, 8)
                        }
                    }
                }
                
                Section {
                    NavigationLink {
                        WortinselnView()
                    } label: {
                        Text("Wortinseln")
                            .font(.headline)
                            .padding(.vertical, 8)
                    }
                }
            }
            .navigationTitle("Zahlen")
            .navigationDestination(for: NumberMode.self) { mode in
                TrainingWrapperView(mode: mode, settings: settings)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink(destination: SettingsView(settings: settings)) {
                        Image(systemName: "gear")
                    }
                }
            }
        }
    }
}

struct TrainingWrapperView: View {
    let mode: NumberMode
    @ObservedObject var settings: SettingsManager
    @StateObject private var voiceRecognition: VoiceRecognitionService
    @StateObject private var viewModel: TrainingViewModel
    
    init(mode: NumberMode, settings: SettingsManager) {
        self.mode = mode
        self.settings = settings
        
        let voiceRecognition = VoiceRecognitionService()
        _voiceRecognition = StateObject(wrappedValue: voiceRecognition)
        _viewModel = StateObject(
            wrappedValue: TrainingViewModel(
                mode: mode,
                tasksPerSession: settings.tasksPerSession,
                direction: settings.trainingDirection,
                voiceRecognition: voiceRecognition
            )
        )
    }
    
    var body: some View {
        TrainingView(
            viewModel: viewModel,
            voiceRecognition: voiceRecognition
        )
    }
}
