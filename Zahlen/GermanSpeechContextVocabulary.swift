import Foundation

/// Biases `SFSpeechRecognitionRequest.contextualStrings` toward Zahlen domain (no target answer leaked).
enum GermanSpeechContextVocabulary {
    private static let converter = NumberToGermanConverter.shared
    
    /// Months + civil time wording + number words in range for the exercise. Keeps size bounded for the Speech API.
    static func contextualPhrases(mode: NumberMode, item: GeneratedItem?) -> [String] {
        var set = Set<String>()
        func add(_ s: String) {
            let t = s.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if t.count >= 2 { set.insert(t) }
        }
        
        for m in 1...12 {
            add(monthGerman(m))
        }
        
        let timeBoost = [
            "uhr", "null", "ein", "eins", "zwei", "drei", "vier", "fünf", "sechs", "sieben", "acht", "neun", "zehn", "elf", "zwölf",
            "halb", "viertel", "nach", "vor", "minute", "minuten",
            "fünf nach", "zehn nach", "zwanzig nach", "fünf vor", "zehn vor",
            "viertel nach", "viertel vor", "fünf vor halb", "fünf nach halb",
            "zwanzig vor", "mittag", "mitternacht",
            "neunzehnhundert", "zweitausend", "hundert", "tausend",
            "erster", "zweiter", "dritter", "vierter", "fünfter", "sechster", "siebter", "achter",
            "neunter", "zehnter", "vierzehnter", "zwanzigster", "einundzwanzigster", "einunddreißigster"
        ]
        timeBoost.forEach { add($0) }
        
        for d in 1...31 {
            let phrase = converter.convert(day: d, month: 1, year: 2020)
            if let first = phrase.split(separator: " ").first {
                add(String(first))
            }
        }
        
        switch mode {
        case .twoDigits:
            for n in 10...99 { add(converter.convert(number: n)) }
        case .threeDigits:
            for n in 100...999 { add(converter.convert(number: n)) }
        case .fourDigits, .allNumbers:
            for n in 0...99 { add(converter.convert(number: n)) }
            for n in stride(from: 100, through: 9900, by: 100) {
                add(converter.convert(number: n))
            }
            for n in stride(from: 1000, through: 9000, by: 1000) {
                add(converter.convert(number: n))
            }
            if mode == .fourDigits || mode == .allNumbers {
                for n in stride(from: 1000, through: 9999, by: 17) {
                    add(converter.convert(number: n))
                }
            }
        case .time:
            for h in 0...23 {
                add(converter.convert(hour: h, minute: 0, style: .formal))
                add(converter.convert(hour: h, minute: 15, style: .informal))
                add(converter.convert(hour: h, minute: 30, style: .informal))
                add(converter.convert(hour: h, minute: 45, style: .informal))
            }
        case .dates:
            break
        }
        
        if let item {
            add(item.numericString.replacingOccurrences(of: " ", with: ""))
            let parts = item.numericString.split { ".:-–".contains($0) }
            parts.forEach { add(String($0)) }
        }
        
        return Array(set)
    }
    
    private static func monthGerman(_ month: Int) -> String {
        let months = ["", "Januar", "Februar", "März", "April", "Mai", "Juni", "Juli", "August", "September", "Oktober", "November", "Dezember"]
        guard month >= 1, month < months.count else { return "" }
        return months[month]
    }
}
