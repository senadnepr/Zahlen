import SwiftUI

struct TrainingView: View {
    @ObservedObject var viewModel: TrainingViewModel
    @ObservedObject private var voiceRecognition: VoiceRecognitionService
    
    enum Field {
        case digits
        case spoken
    }
    @FocusState private var focusedField: Field?
    
    @Environment(\.dismiss) private var dismiss
    
    init(viewModel: TrainingViewModel, voiceRecognition: VoiceRecognitionService) {
        self.viewModel = viewModel
        self.voiceRecognition = voiceRecognition
    }
    
    var body: some View {
        VStack(spacing: 24) {
            
            if viewModel.isSessionComplete {
                VStack(spacing: 20) {
                    Text("Sitzung abgeschlossen!")
                        .font(.largeTitle)
                        .bold()
                    
                    Button("Zurück zum Menü") {
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                }
            } else {
                
                if viewModel.direction == .hearing {
                    Button(action: {
                        viewModel.repeatAudio()
                    }) {
                        Image(systemName: "speaker.wave.2.fill")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 80, height: 80)
                            .padding()
                            .background(Circle().fill(Color.blue.opacity(0.1)))
                    }
                    .padding(.top, 40)
                } else {
                    if let prompt = viewModel.currentItem?.numericString {
                        Text(prompt)
                            .font(.system(size: 44, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                            .padding(.top, 24)
                        Text("Auf Deutsch antworten")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("Ruhige Umgebung hilft. Erkennung läuft mit Apple-Server (Internet). Text unten kannst du korrigieren.")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                }
                
                VStack(spacing: 16) {
                    if viewModel.direction == .speaking {
                        VStack(spacing: 12) {
                            Button {
                                toggleRecording()
                            } label: {
                                Label(
                                    voiceRecognition.isRecording ? "Aufnahme stoppen" : "Aufnahme starten",
                                    systemImage: voiceRecognition.isRecording ? "stop.circle.fill" : "mic.circle.fill"
                                )
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(voiceRecognition.isRecording ? .red : .accentColor)
                            .disabled(viewModel.resultState != .none)
                            
                            if let hint = voiceRecognition.statusMessage {
                                Text(hint)
                                    .font(.caption)
                                    .foregroundStyle(.orange)
                                   .multilineTextAlignment(.center)
                            }
                            
                            if voiceRecognition.isRecording {
                                Text("Zuhören…")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.horizontal)
                        
                        TextField(
                            "Erkanntes Deutsch bearbeiten oder tippen",
                            text: $viewModel.userSpokenAnswer,
                            axis: .vertical
                        )
                        .lineLimit(3...6)
                        .textFieldStyle(.roundedBorder)
                        .focused($focusedField, equals: .spoken)
                        .autocorrectionDisabled(true)
                        .textInputAutocapitalization(.never)
                        .onSubmit { trySubmitSpeaking() }
                        .padding(.horizontal)
                        .disabled(viewModel.resultState != .none)
                    }
            
                    TextField("Oder als Ziffern eingeben (z.B. 42)", text: $viewModel.userDigitsInput)
                        .textFieldStyle(.roundedBorder)
                        .focused($focusedField, equals: .digits)
                        .keyboardType(.numbersAndPunctuation) // For digits, times, dates
                        .autocorrectionDisabled(true)
                        .textInputAutocapitalization(.never)
                        .onSubmit {
                            if !viewModel.userDigitsInput.trimmingCharacters(in: .whitespaces).isEmpty {
                                viewModel.checkAnswer()
                            }
                        }
                        .padding(.horizontal)
                        .disabled(viewModel.resultState != .none)
                        .onChange(of: viewModel.userDigitsInput) {
                            if !viewModel.userDigitsInput.isEmpty {
                                viewModel.inputPreference = .digits
                            }
                        }
                }
                
                if viewModel.resultState == .none {
                    Button(action: {
                        viewModel.checkAnswer()
                    }) {
                        Image(systemName: "checkmark.circle.fill")
                            .resizable()
                            .frame(width: 60, height: 60)
                            .foregroundColor(submitEnabled ? .green : .gray)
                    }
                    .disabled(!submitEnabled)
                }
                
                if viewModel.resultState == .correct {
                    Text("Richtig!")
                        .font(.title)
                        .foregroundColor(.green)
                        .bold()
                } else if viewModel.resultState == .wrong {
                    VStack(spacing: 16) {
                        Text("Falsch!")
                            .font(.title)
                            .foregroundColor(.red)
                            .bold()
                        
                        // Text("Richtig: \(viewModel.currentItem?.targetText ?? "") (\(viewModel.currentItem?.numericString ?? ""))")
                        Text("Richtig: \(viewModel.currentItem?.targetText ?? "")")
                            .font(.headline)
                            .foregroundColor(.secondary)
                            // .multilineTextAlignment(.center)
                        
                        HStack(spacing: 20) {
                            Button("Wiederholen") {
                                voiceRecognition.stopRecording()
                                viewModel.userDigitsInput = ""
                                viewModel.userSpokenAnswer = ""
                                viewModel.resultState = .none
                                viewModel.repeatAudio()
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                    focusedField = focusAfterRepeat
                                }
                            }
                            .buttonStyle(.bordered)
                            
                            Button("Weiter") {
                                viewModel.advance()
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                    focusedField = focusAfterRepeat
                                }
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                }
                
                Spacer()
            }
        }
        .padding()
        .navigationTitle(viewModel.mode.rawValue)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if !viewModel.isSessionComplete {
                    Text("\(min(viewModel.tasksCompleted + 1, viewModel.tasksPerSession))/\(viewModel.tasksPerSession)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .monospacedDigit()
                }
            }
        }
        .onAppear {
            focusedField = initialFocus
        }
        .onChange(of: viewModel.currentItem?.targetText) {
            if viewModel.resultState == .none {
                focusedField = initialFocus
            }
        }
        .onChange(of: viewModel.currentItem?.numericString) {
            voiceRecognition.stopRecording()
        }
        .onChange(of: viewModel.resultState) {
            if viewModel.resultState != .none {
                voiceRecognition.stopRecording()
            }
        }
        .onChange(of: voiceRecognition.transcribedText) { _, new in
            guard viewModel.direction == .speaking else { return }
            viewModel.userSpokenAnswer = new
        }
        .onDisappear {
            voiceRecognition.stopRecording()
        }
    }
    
    private var submitEnabled: Bool {
        let digits = !viewModel.userDigitsInput.trimmingCharacters(in: .whitespaces).isEmpty
        let spoken = !viewModel.userSpokenAnswer.trimmingCharacters(in: .whitespaces).isEmpty
        if viewModel.direction == .speaking {
            return spoken || digits
        }
        return digits
    }
    
    private var initialFocus: Field {
        if viewModel.direction == .speaking { return .spoken }
        return .digits
    }
    
    private var focusAfterRepeat: Field {
        switch viewModel.inputPreference {
        case .digits: return .digits
        case .spoken: return .spoken
        }
    }
    
    private func trySubmitSpeaking() {
        guard viewModel.direction == .speaking else { return }
        if !viewModel.userSpokenAnswer.trimmingCharacters(in: .whitespaces).isEmpty
            || !viewModel.userDigitsInput.trimmingCharacters(in: .whitespaces).isEmpty {
            viewModel.checkAnswer()
        }
    }
    
    private func toggleRecording() {
        if voiceRecognition.isRecording {
            voiceRecognition.stopRecording()
            return
        }
        viewModel.voiceRecognition.requestAuthorization { granted in
            guard granted else { return }
            do {
                try viewModel.voiceRecognition.startRecording(sessionContext: VoiceRecognitionService.SessionContext(
                    mode: viewModel.mode,
                    item: viewModel.currentItem
                ))
            } catch {
                // `VoiceRecognitionService` sets `statusMessage` for engine failures.
            }
        }
    }
}
