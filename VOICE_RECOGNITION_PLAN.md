# Implementation Plan: Voice Recognition

## Goal
Add "Reverse Training" functionality where the app displays a number, time, or date on screen (e.g., "14:30"), and the user must speak the correct German words ("vierzehn Uhr dreißig" or "halb drei"). The app interprets the user's speech and validates it against the generated target.

## Technology Stack Needed
- `Speech` framework: specifically `SFSpeechRecognizer` to convert audio to text.
- `AVFoundation`: specifically `AVAudioEngine` and `AVAudioSession` for capturing live microphone data safely alongside the existing TTS service.

## Proposed Changes

### 1. Permissions & Plist
- **[MODIFY] Info.plist (or Xcode target properties)**
  - Add `NSSpeechRecognitionUsageDescription` so the app can ask for transcription permissions.
  - Add `NSMicrophoneUsageDescription` so the app can ask for microphone access.

### 2. `SpeechRecognitionService.swift`
- **[NEW] SpeechRecognitionService.swift**
  - Implement a `SpeechRecognizing` protocol for easy mocking in SwiftUI Previews.
  - Manages `AVAudioEngine`, `SFSpeechAudioBufferRecognitionRequest`, and `SFSpeechRecognizer(locale: Locale(identifier: "de-DE"))`.
  - Expose state variables for `isListening` and the `transcribedText`.
  - Handle `AVAudioSession` carefully to ensure it doesn't conflict with the `SpeechService` TTS.

### 3. `GermanAnswerMatcher.swift`
- **[NEW] GermanAnswerMatcher.swift**
  - Text validation from `SFSpeechRecognizer` won't be perfect.
  - Implement a normalization method to lowercased, trim spaces, and handle umlaut variations (`ae` to `ä`).
  - Implement basic fuzzy matching logic or token-based checks to handle common ASR typos or formatting mismatches (like returning "24" instead of "vierundzwanzig" or dropping an "h").

### 4. `TrainingViewModel.swift` & `TrainingView.swift`
- **[MODIFY] TrainingViewModel.swift**
  - Add state for `voiceTranscript`.
  - Add a `checkVoiceAnswer()` method that utilizes `GermanAnswerMatcher` to validate input.
- **[MODIFY] TrainingView.swift**
  - Add a persistent Microphone button to toggle listening.
  - Show the live `voiceTranscript` to the user so they can see what the app is hearing.
- **[MODIFY] SettingsView.swift**
  - Allow user to toggle between "Typing Mode" and "Voice Mode".

## Challenges & UX
- `SFSpeechRecognizer` is highly accurate but sometimes outputs formatted numbers (e.g. user says "vierundzwanzig", API transcribes "24"). We will need to either parse the numeric output directly or force the locale to maximize verbatim string results, which is a manageable but critical implementation detail to test.
