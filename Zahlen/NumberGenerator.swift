import Foundation

struct GeneratedItem: Equatable {
    let numericString: String // Visual representation (e.g., "42", "14:30", "21.03.2024")
    let targetText: String    // Target German text
    let type: ItemType
    let timeStyle: NumberToGermanConverter.TimeStyle?
    
    enum ItemType: Equatable {
        case number(Int)
        case time(hour: Int, minute: Int)
        case date(day: Int, month: Int, year: Int)
    }
    
    init(
        numericString: String,
        targetText: String,
        type: ItemType,
        timeStyle: NumberToGermanConverter.TimeStyle? = nil
    ) {
        self.numericString = numericString
        self.targetText = targetText
        self.type = type
        self.timeStyle = timeStyle
    }
    
    func matchesNumericAnswer(_ rawInput: String) -> Bool {
        let cleaned = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return false }
        
        if cleaned == numericString {
            return true
        }
        
        switch type {
        case .number:
            return false
        case .time:
            guard let parsed = Self.parseTime(cleaned) else { return false }
            return matchesTime(hour: parsed.hour, minute: parsed.minute)
        case .date(let day, let month, let year):
            guard let parsed = Self.parseDate(cleaned) else { return false }
            return parsed.day == day && parsed.month == month && parsed.year == year
        }
    }
    
    func matchesTime(hour: Int, minute: Int) -> Bool {
        guard case .time(let expectedHour, let expectedMinute) = type else { return false }
        guard minute == expectedMinute else { return false }
        
        switch timeStyle ?? .formal {
        case .formal:
            return hour == expectedHour
        case .informal:
            return Self.normalizedToTwelveHour(hour) == Self.normalizedToTwelveHour(expectedHour)
        }
    }
    
    static func parseTime(_ rawInput: String) -> (hour: Int, minute: Int)? {
        let pattern = #"(?<!\d)(\d{1,2})\s*:\s*(\d{2})(?!\d)"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        
        let nsString = rawInput as NSString
        let range = NSRange(location: 0, length: nsString.length)
        guard let match = regex.firstMatch(in: rawInput, options: [], range: range),
              match.numberOfRanges >= 3,
              let hourRange = Range(match.range(at: 1), in: rawInput),
              let minuteRange = Range(match.range(at: 2), in: rawInput),
              let hour = Int(rawInput[hourRange]),
              let minute = Int(rawInput[minuteRange]),
              hour >= 0, hour < 24,
              minute >= 0, minute < 60 else {
            return nil
        }
        
        return (hour, minute)
    }
    
    static func parseDate(_ rawInput: String) -> (day: Int, month: Int, year: Int)? {
        let nsString = rawInput as NSString
        let range = NSRange(location: 0, length: nsString.length)
        
        let numericPatterns = [
            #"(?<!\d)(\d{1,2})\s*\.\s*(\d{1,2})\s*\.\s*(\d{4})(?!\d)"#,
            #"(?<!\d)(\d{1,2})\s*/\s*(\d{1,2})\s*/\s*(\d{4})(?!\d)"#,
            #"(?<!\d)(\d{1,2})\s*-\s*(\d{1,2})\s*-\s*(\d{4})(?!\d)"#
        ]
        
        for numericPattern in numericPatterns {
            if let regex = try? NSRegularExpression(pattern: numericPattern),
               let match = regex.firstMatch(in: rawInput, options: [], range: range),
               match.numberOfRanges >= 4,
               let dayRange = Range(match.range(at: 1), in: rawInput),
               let monthRange = Range(match.range(at: 2), in: rawInput),
               let yearRange = Range(match.range(at: 3), in: rawInput),
               let day = Int(rawInput[dayRange]),
               let month = Int(rawInput[monthRange]),
               let year = Int(rawInput[yearRange]) {
                return (day, month, year)
            }
        }
        
        let monthNamePattern = #"(?<!\d)(\d{1,2})\s+([[:alpha:]äöüÄÖÜ]+)\s+(\d{4})(?!\d)"#
        if let regex = try? NSRegularExpression(pattern: monthNamePattern, options: [.caseInsensitive]),
           let match = regex.firstMatch(in: rawInput, options: [], range: range),
           match.numberOfRanges >= 4,
           let dayRange = Range(match.range(at: 1), in: rawInput),
           let monthNameRange = Range(match.range(at: 2), in: rawInput),
           let yearRange = Range(match.range(at: 3), in: rawInput),
           let day = Int(rawInput[dayRange]),
           let year = Int(rawInput[yearRange]),
           let month = monthNumber(forGermanName: String(rawInput[monthNameRange])) {
            return (day, month, year)
        }
        
        return nil
    }
    
    private static func normalizedToTwelveHour(_ hour: Int) -> Int {
        let normalized = hour % 12
        return normalized == 0 ? 12 : normalized
    }
    
    private static func monthNumber(forGermanName rawMonth: String) -> Int? {
        let normalized = rawMonth
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        
        let months: [String: Int] = [
            "januar": 1,
            "februar": 2,
            "märz": 3,
            "maerz": 3,
            "april": 4,
            "mai": 5,
            "juni": 6,
            "juli": 7,
            "august": 8,
            "september": 9,
            "oktober": 10,
            "november": 11,
            "dezember": 12
        ]
        
        return months[normalized]
    }
}

class NumberGenerator: NumberGenerating {
    private var alreadyUsedNumbers = Set<Int>()
    private var alreadyUsedTimes = Set<String>()
    private var alreadyUsedDates = Set<String>()
    
    func resetSession() {
        alreadyUsedNumbers.removeAll()
        alreadyUsedTimes.removeAll()
        alreadyUsedDates.removeAll()
    }
    
    func generate(for mode: NumberMode) -> GeneratedItem {
        switch mode {
        case .twoDigits:
            return generateNumber(in: 10...99)
        case .threeDigits:
            return generateNumber(in: 100...999)
        case .fourDigits:
            return generateNumber(in: 1000...9999)
        case .allNumbers:
            return generateAllNumbersBalanced()
        case .time:
            return generateTime()
        case .dates:
            return generateDate()
        }
    }
    
    private func generateAllNumbersBalanced() -> GeneratedItem {
        let bucket = Int.random(in: 0...3)
        return generateNumber(in: Self.rangeForAllNumbersBucket(bucket))
    }
    
    static func rangeForAllNumbersBucket(_ bucket: Int) -> ClosedRange<Int> {
        switch bucket {
        case 0:
            return 0...9
        case 1:
            return 10...99
        case 2:
            return 100...999
        default:
            return 1000...9999
        }
    }
    
    private func generateNumber(in range: ClosedRange<Int>) -> GeneratedItem {
        var randomInt = Int.random(in: range)
        
        // Anti-repetition check within session
        // If range is exhausted, it could infinite loop, but realistically ranges are large enough compared to typical sessions (max 50)
        var attempts = 0
        while alreadyUsedNumbers.contains(randomInt) && attempts < 100 {
            randomInt = Int.random(in: range)
            attempts += 1
        }
        alreadyUsedNumbers.insert(randomInt)
        
        let germanText = NumberToGermanConverter.shared.convert(number: randomInt)
        return GeneratedItem(
            numericString: "\(randomInt)",
            targetText: germanText,
            type: .number(randomInt)
        )
    }
    
    private func generateTime() -> GeneratedItem {
        var isInformal = Bool.random()
        var hour = Int.random(in: 0...23)
        var minute = isInformal ? (Int.random(in: 0...11) * 5) : Int.random(in: 0...59)
        
        var timeStr = String(format: "%02d:%02d", hour, minute)
        var uniquenessKey = "\(timeStr)_\(isInformal ? "informal" : "formal")"
        
        var attempts = 0
        while alreadyUsedTimes.contains(uniquenessKey) && attempts < 100 {
            isInformal = Bool.random()
            hour = Int.random(in: 0...23)
            minute = isInformal ? (Int.random(in: 0...11) * 5) : Int.random(in: 0...59)
            timeStr = String(format: "%02d:%02d", hour, minute)
            uniquenessKey = "\(timeStr)_\(isInformal ? "informal" : "formal")"
            attempts += 1
        }
        alreadyUsedTimes.insert(uniquenessKey)
        
        let style: NumberToGermanConverter.TimeStyle = isInformal ? .informal : .formal
        let germanText = NumberToGermanConverter.shared.convert(hour: hour, minute: minute, style: style)
        
        return GeneratedItem(
            numericString: timeStr,
            targetText: germanText,
            type: .time(hour: hour, minute: minute),
            timeStyle: style
        )
    }
    
    private func generateDate() -> GeneratedItem {
        // Simple random date. Year from 1000 to 2099
        let year = Int.random(in: 1000...2099)
        let month = Int.random(in: 1...12)
        
        // Simplistic days in month logic
        let daysInMonth: Int
        switch month {
        case 2:
            let isLeap = (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0)
            daysInMonth = isLeap ? 29 : 28
        case 4, 6, 9, 11:
            daysInMonth = 30
        default:
            daysInMonth = 31
        }
        
        let day = Int.random(in: 1...daysInMonth)
        let dateStr = String(format: "%02d.%02d.%04d", day, month, year)
        
        if alreadyUsedDates.contains(dateStr) {
            // Keep it simple if collision happens
            return generateDate() 
        }
        alreadyUsedDates.insert(dateStr)
        
        let germanText = NumberToGermanConverter.shared.convert(day: day, month: month, year: year)
        return GeneratedItem(
            numericString: dateStr,
            targetText: germanText,
            type: .date(day: day, month: month, year: year)
        )
    }
}
