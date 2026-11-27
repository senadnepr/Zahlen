# Review Notes - 2026-04-02

## Findings

### 1. High: speaking mode blocks numeric fallback when transcript is non-empty

In `Zahlen/AnswerValidator.swift`, `AnswerValidator.validate` returns the spoken-result path immediately whenever:

- `direction == .speaking`
- `cleanedSpoken` is not empty

That means the digits fallback is never evaluated in this case.

Why this matters:

- `Zahlen/TrainingView.swift` explicitly presents both inputs in speaking mode.
- The UI text suggests the recognized transcript can be edited, and also offers entering digits as an alternative.
- If ASR fills `userSpokenAnswer` with an incorrect transcript, and the user enters correct digits, validation still returns the spoken result and marks the answer wrong unless the transcript is manually cleared.

Suggested follow-up:

- Decide whether digits should be a real fallback in speaking mode.
- If yes, update validation order or combine the checks.
- Add a test where:
  - `direction == .speaking`
  - `spoken` is wrong
  - `digits` is correct
  - expected result is correct via `.digits`

Relevant files:

- `Zahlen/AnswerValidator.swift`
- `Zahlen/TrainingView.swift`

### 2. Medium: fuzzy matching is too permissive for short German number words

In `Zahlen/GermanAnswerMatcher.swift`, `fuzzyMatch` uses:

- `allowed = max(2, maxLen / 5)`

This creates false positives for short words because the minimum threshold is always `2`.

Example risk:

- `"zehn"` vs `"neun"` has Levenshtein distance `2`
- with the current rule, that is still accepted

Why this matters:

- The app trains short German number words very often.
- Many of them are similar enough that a distance of 2 is too forgiving.
- This can silently mark wrong spoken answers as correct.

Suggested follow-up:

- Tighten the threshold for short strings.
- Consider allowing fuzzy matching only for longer phrases.
- Consider stricter rules for one-word number answers than for longer time/date phrases.
- Add negative tests for near-miss words such as:
  - `zehn` vs `neun`
  - other short-number confusions

Relevant file:

- `Zahlen/GermanAnswerMatcher.swift`

## Verification Note

I could not run `xcodebuild test` successfully in the current environment because the active developer directory points to Command Line Tools instead of a full Xcode installation.
