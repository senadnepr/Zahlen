import XCTest
@testable import Zahlen

final class GermanAnswerMatcherTests: XCTestCase {
    
    func testExactGermanMatch() {
        let item = GeneratedItem(numericString: "42", targetText: "zweiundvierzig", type: .number(42))
        XCTAssertTrue(GermanAnswerMatcher.matchesSpokenAnswer(transcript: "zweiundvierzig", expected: item.targetText, item: item))
    }
    
    func testFuzzyMinorTypo() {
        let item = GeneratedItem(numericString: "21", targetText: "einundzwanzig", type: .number(21))
        XCTAssertTrue(GermanAnswerMatcher.matchesSpokenAnswer(transcript: "einundzwanzeg", expected: item.targetText, item: item))
    }
    
    func testASRReturnsDigitsForNumber() {
        let item = GeneratedItem(numericString: "24", targetText: "vierundzwanzig", type: .number(24))
        XCTAssertTrue(GermanAnswerMatcher.matchesSpokenAnswer(transcript: "24", expected: item.targetText, item: item))
        XCTAssertTrue(GermanAnswerMatcher.matchesSpokenAnswer(transcript: "Es ist 24", expected: item.targetText, item: item))
    }
    
    func testTimeNumericInTranscript() {
        let item = GeneratedItem(
            numericString: "14:30",
            targetText: "vierzehn Uhr dreißig",
            type: .time(hour: 14, minute: 30),
            timeStyle: .formal
        )
        XCTAssertTrue(GermanAnswerMatcher.matchesSpokenAnswer(transcript: "14:30", expected: item.targetText, item: item))
        XCTAssertTrue(GermanAnswerMatcher.matchesSpokenAnswer(transcript: "14 : 30", expected: item.targetText, item: item))
    }
    
    func testGermanTimePhrase() {
        let item = GeneratedItem(
            numericString: "14:30",
            targetText: "vierzehn Uhr dreißig",
            type: .time(hour: 14, minute: 30),
            timeStyle: .formal
        )
        XCTAssertTrue(GermanAnswerMatcher.matchesSpokenAnswer(transcript: "vierzehn uhr dreißig", expected: item.targetText, item: item))
    }
    
    func testFormalTimeRejectsTwelveHourEquivalentDigits() {
        let item = GeneratedItem(
            numericString: "19:45",
            targetText: "neunzehn Uhr fünfundvierzig",
            type: .time(hour: 19, minute: 45),
            timeStyle: .formal
        )
        
        XCTAssertFalse(GermanAnswerMatcher.matchesSpokenAnswer(transcript: "07:45", expected: item.targetText, item: item))
    }
    
    func testInformalTimeAcceptsTwelveHourEquivalentDigits() {
        let item = GeneratedItem(
            numericString: "19:45",
            targetText: "viertel vor acht",
            type: .time(hour: 19, minute: 45),
            timeStyle: .informal
        )
        
        XCTAssertTrue(GermanAnswerMatcher.matchesSpokenAnswer(transcript: "07:45", expected: item.targetText, item: item))
        XCTAssertTrue(GermanAnswerMatcher.matchesSpokenAnswer(transcript: "7:45", expected: item.targetText, item: item))
    }
    
    func testFormalMidnightRejectsTwelveAsTranscript() {
        let item = GeneratedItem(
            numericString: "00:00",
            targetText: "null Uhr",
            type: .time(hour: 0, minute: 0),
            timeStyle: .formal
        )
        
        XCTAssertFalse(GermanAnswerMatcher.matchesSpokenAnswer(transcript: "12:00", expected: item.targetText, item: item))
    }
    
    func testInformalMidnightAcceptsTwelveAsTranscript() {
        let item = GeneratedItem(
            numericString: "00:00",
            targetText: "zwölf Uhr",
            type: .time(hour: 0, minute: 0),
            timeStyle: .informal
        )
        
        XCTAssertTrue(GermanAnswerMatcher.matchesSpokenAnswer(transcript: "12:00", expected: item.targetText, item: item))
    }
    
    func testDateNumeric() {
        let item = GeneratedItem(numericString: "21.03.2024", targetText: "einundzwanzigster März zweitausendvierundzwanzig", type: .date(day: 21, month: 3, year: 2024))
        XCTAssertTrue(GermanAnswerMatcher.matchesSpokenAnswer(transcript: "21.03.2024", expected: item.targetText, item: item))
        XCTAssertTrue(GermanAnswerMatcher.matchesSpokenAnswer(transcript: "21.3.2024", expected: item.targetText, item: item))
        XCTAssertTrue(GermanAnswerMatcher.matchesSpokenAnswer(transcript: "21/03/2024", expected: item.targetText, item: item))
        XCTAssertTrue(GermanAnswerMatcher.matchesSpokenAnswer(transcript: "21-03-2024", expected: item.targetText, item: item))
        XCTAssertTrue(GermanAnswerMatcher.matchesSpokenAnswer(transcript: "21 März 2024", expected: item.targetText, item: item))
    }
    
    func testRejectWrongNumber() {
        let item = GeneratedItem(numericString: "10", targetText: "zehn", type: .number(10))
        XCTAssertFalse(GermanAnswerMatcher.matchesSpokenAnswer(transcript: "11", expected: item.targetText, item: item))
        XCTAssertFalse(GermanAnswerMatcher.matchesSpokenAnswer(transcript: "elf", expected: item.targetText, item: item))
    }
    
    func testEmptyTranscript() {
        let item = GeneratedItem(numericString: "1", targetText: "eins", type: .number(1))
        XCTAssertFalse(GermanAnswerMatcher.matchesSpokenAnswer(transcript: "   ", expected: item.targetText, item: item))
    }
}
