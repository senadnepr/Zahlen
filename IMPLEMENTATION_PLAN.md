# Implementation Plan: Voice Answer Validation (Zahlen)

## 1. Goal

Add **“Reverse training”**: the app shows a **number, time, or date as digits** on screen (e.g. `14:30`, `21.03.2024`), and the user must **speak** the correct German (`vierzehn Uhr dreißig`, `halb drei`, etc.). Speech is converted to text and validated against the generated target from `NumberToGermanConverter`.

The existing **hearing** flow (hear TTS → type answer) stays; the new path is an additional **training direction**, not a replacement.

## 2. Scope

| In scope | Out of scope (later) |
|----------|----------------------|
| Push-to-talk or tap-to-record, German (`de-DE`) recognition | Background / hands-free always listening |
| Permissions + basic error UI (mic denied, recognition unavailable) | Third-party cloud STT (unless product requires it) |
| Fuzzy / normalized string match vs expected text; optional numeric fallback when ASR returns digits | Perfect phonetic scoring |
| User setting to choose hearing vs speaking-style session | — |

## 3. Prerequisites

### 3.1 Info.plist

- `NSSpeechRecognitionUsageDescription` — short German explanation (e.g. why speech is analyzed).
- `NSMicrophoneUsageDescription` — why the mic is used.

### 3.2 Capabilities / entitlements

- No special entitlement for standard in-app `SFSpeechRecognizer` beyond user consent; verify **Speech Recognition** is enabled for the target if Xcode offers it (depends on template).

### 3.3 Availability checks

- `SFSpeechRecognizer.authorizationStatus()` and request authorization before recording.
- `SFSpeechRecognizer(locale: Locale(identifier: "de-DE"))?.isAvailable` — handle `false` (show message, fall back to text input).

## 4. Product model: training direction

Introduce something like:

```swift
enum TrainingDirection {
    case hearing   // current: TTS plays, user types (and later can add voice answer here too)
    case speaking  // reverse: show numericString, user speaks; no TTS prompt (or optional replay of expected answer only after check)
}
```

| Mode | Prompt | Answer |
|------|--------|--------|
| **hearing** | `SpeechService` reads `targetText` | Typed digits/words (today); voice can be added later as optional |
| **speaking** | Large display of `currentItem?.numericString` | Voice → transcript → match; text fields can stay as fallback |

**Settings:** `@AppStorage` boolean, e.g. `trainSpeaking` (or clearer `trainingDirection` / `preferReverseTraining`), exposed in **`SettingsView`**. Wire **`SettingsManager`** if you centralize app storage, or keep `@AppStorage` on the wrapper that creates `TrainingViewModel` (same pattern as `tasksPerSession`).

**Entry:** `HomeView` / navigation can pass direction into `TrainingWrapperView`, or read the same `AppStorage` key when creating `TrainingViewModel`.

## 5. Architecture

### 5.1 New component: `VoiceRecognizerService` / `SpeechRecognitionService`

Same responsibility under either name:

- Singleton or `ObservableObject` managing **`AVAudioEngine`**, **`SFSpeechAudioBufferRecognitionRequest`**, **`SFSpeechRecognizer(locale: Locale(identifier: "de-DE"))`**.
- Expose **`@Published var transcribedText: String`** (updates on partial results for UI).
- **`startRecording()` / `stopRecording()`** (or async variants) and cancellation when the view disappears.

Optional API shape (from earlier draft):

- `func startListening() async throws`
- Partial/final callbacks or `AsyncStream<String>` for final transcript only.

Rules:

- Cancel any in-flight recognition task when the user leaves the screen or starts a new take (`onDisappear`).
- **`AVAudioSession`**: `.playAndRecord` or `.record`, coordinated with TTS so speaking vs hearing does not leave the session in a bad state (see §7).

### 5.2 `TrainingViewModel` changes

- Property **`trainingDirection: TrainingDirection`** (from init or environment).
- Integrate **`VoiceRecognizerService`** (or protocol **`SpeechRecognizing`** for tests).
- State: `isListening`, `voiceTranscript` / binding to service `transcribedText`, `lastRecognitionError`.
- **`checkVoiceAnswer()`**: take final transcript → **`GermanAnswerMatcher`** (§6) → same `resultState` / haptics / advance as typed answers.
- **Submit policy:** run validation on **final** recognition result and/or explicit **“Prüfen”** button. Avoid auto-submit on every **partial** update (reduces false positives). If auto-check is used, gate on `isFinal` from the speech API only.

### 5.3 `TrainingView` changes

- When `trainingDirection == .speaking`: emphasize **numeric** prompt; show **microphone** control (“Hold to speak” or tap start/stop).
- Show **live transcription** under the button so the user sees what the system heard (builds trust).
- When `trainingDirection == .hearing`: keep current speaker + text fields; optionally add mic later.

Disable mic while `resultState != .none` or while TTS plays in hearing mode.

## 6. Matching logic (critical)

ASR will not match verbatim. Implement **`GermanAnswerMatcher`** (or equivalent):

1. **Normalize**: lowercase, trim, collapse whitespace, Unicode normalize if needed for umlauts.
2. **Optional**: strip punctuation; map `ae/oe/ue` ↔ `ä/ö/ü` where product agrees.
3. **String match**:
   - Exact after normalization (fast path).
   - Else **fuzzy**: Levenshtein or distance with threshold scaled by expected length; for long dates, **token / substring** checks (key words present).
4. **ASR returns digits** (real issue): e.g. user says *vierundzwanzig*, transcript is `24`. Mitigations:
   - Try to **parse** numeric fragments from the transcript (times `14:30`, integers) and compare to `GeneratedItem`’s numeric value / components **in addition to** string match against `targetText`.
   - Locale and dictation heuristics cannot be fully “forced” to verbatim German; **testing** on device is mandatory for this branch.

Unit-test `GermanAnswerMatcher` with synthetic ASR-like noise and **numeric-only** transcripts where applicable.

## 7. Interaction with `SpeechService` (TTS)

- **Hearing mode:** replay → TTS; user answers (typed/voice later).
- **Speaking mode:** **do not** play the answer automatically at task start (otherwise it leaks the solution). Optional: play **after** success/failure for learning, or remain silent.
- Before starting the mic: **stop** ongoing TTS (`SpeechService` already can stop the synthesizer); reconfigure `AVAudioSession` so recording and playback do not conflict. Consider a tiny **`AudioSessionCoordinator`** if logic spreads.

## 8. Testing

| Layer | What to test |
|-------|----------------|
| Unit | `GermanAnswerMatcher` — exact, fuzzy, garbage, **digit-only** transcript vs expected item |
| Unit | Normalization (umlauts, spaces) |
| Integration | Protocol + fake recognizer; UI test with injected fake |
| Device | Quiet room, German locale, airplane mode (on-device recognition path when available) |

## 9. Rollout phases

1. **Phase A:** `GermanAnswerMatcher` + fake `SpeechRecognizing` + UI shell (debug or feature-flag).
2. **Phase B:** Real `SFSpeechRecognizer` on device, **speaking** mode end-to-end with **Settings** toggle.
3. **Phase C:** Threshold tuning from beta; optional polish (hold-to-talk, haptics on start/stop).

## 10. Risks and mitigations

| Risk | Mitigation |
|------|------------|
| Recognition unavailable offline | Message + keep text input |
| TTS + mic session conflict | Coordinator; clear mode-specific order (§7) |
| Privacy (server-side recognition) | Privacy copy; prefer on-device when iOS allows |
| Long compounds / ASR errors | Fuzzy + repeat; numeric fallback (§6) |
| Partial results trigger wrong submit | Only **final** transcript or explicit submit button (§5.2) |

## 11. Files to add or touch (estimate)

| Action | File |
|--------|------|
| Add | `VoiceRecognizerService.swift` or `SpeechRecognitionService.swift` |
| Add | `GermanAnswerMatcher.swift` |
| Add | `SpeechRecognizing.swift` (protocol) |
| Add | `TrainingDirection.swift` (or nest in existing module) |
| Edit | `TrainingViewModel.swift` |
| Edit | `TrainingView.swift` |
| Edit | `HomeView.swift` / `TrainingWrapperView.swift` — pass or read direction |
| Edit | `SettingsView.swift` + optionally `SettingsManager.swift` — `AppStorage` toggle |
| Edit | `Info.plist` / target Info |
| Add | `GermanAnswerMatcherTests.swift` |
| Edit | `project_overview.md` (after shipping) |

## 12. Alignment notes (merged plans)

This document merges the earlier **voice-only** plan with the **Reverse training / Voice Recognition** outline:

- Same stack: **Speech** + **AVFoundation** (`SFSpeechRecognizer`, `AVAudioEngine`).
- Same plist keys.
- Adds **`TrainingDirection`**, **numeric prompt in speaking mode**, **settings toggle**, **live transcription**, and explicit handling when **STT outputs numbers instead of words**.
- Keeps **matcher**, **audio session ordering**, **protocol for tests**, and **phased rollout**.

---

*Document version: 1.1 — Zahlen MVVM; `NumberToGermanConverter` remains source of truth for expected German text.*
