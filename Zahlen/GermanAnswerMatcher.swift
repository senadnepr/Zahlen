import Foundation

enum GermanAnswerMatcher {
    
    /// Whether `transcript` is an acceptable match for the expected German phrase or the same value as `item`.
    static func matchesSpokenAnswer(transcript: String, expected targetText: String, item: GeneratedItem) -> Bool {
        let t = normalize(transcript)
        guard !t.isEmpty else { return false }
        if t == normalize(targetText) { return true }
        if fuzzyMatch(transcript: t, expected: normalize(targetText)) { return true }
        return numericTranscriptMatchesItem(transcript: t, item: item)
    }
    
    // MARK: - String normalization & fuzzy match
    
    static func normalize(_ raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        s = s.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        s = applyUmlautShortcuts(s)
        return s
    }
    
    private static func applyUmlautShortcuts(_ s: String) -> String {
        s.replacingOccurrences(of: "ae", with: "ä")
            .replacingOccurrences(of: "oe", with: "ö")
            .replacingOccurrences(of: "ue", with: "ü")
    }
    
    /// Edit distance with a length-based threshold (tuned for ASR-like variation).
    private static func fuzzyMatch(transcript: String, expected: String) -> Bool {
        guard !expected.isEmpty else { return false }
        let maxLen = max(transcript.count, expected.count)
        let allowed = max(2, maxLen / 5)
        return levenshtein(transcript, expected) <= allowed
    }
    
    private static func levenshtein(_ a: String, _ b: String) -> Int {
        let aChars = Array(a)
        let bChars = Array(b)
        var prev = Array(0...bChars.count)
        var curr = Array(repeating: 0, count: bChars.count + 1)
        for i in 1...aChars.count {
            curr[0] = i
            for j in 1...bChars.count {
                let cost = aChars[i - 1] == bChars[j - 1] ? 0 : 1
                curr[j] = min(
                    prev[j] + 1,
                    curr[j - 1] + 1,
                    prev[j - 1] + cost
                )
            }
            swap(&prev, &curr)
        }
        return prev[bChars.count]
    }
    
    // MARK: - Numeric / formatted transcripts (ASR often returns digits)
    
    private static func numericTranscriptMatchesItem(transcript: String, item: GeneratedItem) -> Bool {
        switch item.type {
        case .number(let value):
            return integerInTranscript(transcript, expected: value)
        case .time:
            if let parsed = GeneratedItem.parseTime(transcript) {
                return item.matchesTime(hour: parsed.hour, minute: parsed.minute)
            }
            return false
        case .date:
            if item.matchesNumericAnswer(transcript) {
                return true
            }
            let compact = item.numericString.replacingOccurrences(of: " ", with: "")
            let tCompact = transcript.replacingOccurrences(of: " ", with: "")
            return tCompact == compact
        }
    }
    
    private static func integerInTranscript(_ transcript: String, expected: Int) -> Bool {
        let exp = String(expected)
        if transcript == exp { return true }
        let digitsOnly = transcript.filter(\.isNumber)
        if digitsOnly == exp { return true }
        if let firstRun = firstIntegerSubstring(in: transcript), firstRun == exp { return true }
        return false
    }
    
    private static func firstIntegerSubstring(in transcript: String) -> String? {
        var run = ""
        for ch in transcript {
            if ch.isNumber {
                run.append(ch)
            } else if !run.isEmpty {
                break
            }
        }
        return run.isEmpty ? nil : run
    }
    
}
