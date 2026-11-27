import XCTest
@testable import Zahlen

final class TimeValidationTests: XCTestCase {
    func testFormalTimeRequiresExactTwentyFourHourMatch() {
        let item = GeneratedItem(
            numericString: "19:45",
            targetText: "neunzehn Uhr fünfundvierzig",
            type: .time(hour: 19, minute: 45),
            timeStyle: .formal
        )
        
        XCTAssertTrue(item.matchesNumericAnswer("19:45"))
        XCTAssertFalse(item.matchesNumericAnswer("07:45"))
        XCTAssertFalse(item.matchesNumericAnswer("7:45"))
    }
    
    func testInformalTimeAcceptsTwelveHourEquivalent() {
        let item = GeneratedItem(
            numericString: "19:45",
            targetText: "viertel vor acht",
            type: .time(hour: 19, minute: 45),
            timeStyle: .informal
        )
        
        XCTAssertTrue(item.matchesNumericAnswer("19:45"))
        XCTAssertTrue(item.matchesNumericAnswer("07:45"))
        XCTAssertTrue(item.matchesNumericAnswer("7:45"))
        XCTAssertFalse(item.matchesNumericAnswer("08:45"))
    }
    
    func testDateDigitsAllowFlexibleFormatting() {
        let item = GeneratedItem(
            numericString: "21.03.2024",
            targetText: "einundzwanzigster März zweitausendvierundzwanzig",
            type: .date(day: 21, month: 3, year: 2024)
        )
        
        XCTAssertTrue(item.matchesNumericAnswer("21.03.2024"))
        XCTAssertTrue(item.matchesNumericAnswer("21.3.2024"))
        XCTAssertTrue(item.matchesNumericAnswer("21/03/2024"))
        XCTAssertTrue(item.matchesNumericAnswer("21-03-2024"))
        XCTAssertTrue(item.matchesNumericAnswer("21 März 2024"))
        XCTAssertFalse(item.matchesNumericAnswer("22.03.2024"))
    }
    
    func testFormalMidnightRequiresExactZeroHour() {
        let item = GeneratedItem(
            numericString: "00:00",
            targetText: "null Uhr",
            type: .time(hour: 0, minute: 0),
            timeStyle: .formal
        )
        
        XCTAssertTrue(item.matchesNumericAnswer("00:00"))
        XCTAssertFalse(item.matchesNumericAnswer("12:00"))
        XCTAssertFalse(item.matchesNumericAnswer("01:00"))
    }
    
    func testInformalMidnightAcceptsTwelveHourEquivalent() {
        let item = GeneratedItem(
            numericString: "00:00",
            targetText: "zwölf Uhr",
            type: .time(hour: 0, minute: 0),
            timeStyle: .informal
        )
        
        XCTAssertTrue(item.matchesNumericAnswer("00:00"))
        XCTAssertTrue(item.matchesNumericAnswer("12:00"))
        XCTAssertFalse(item.matchesNumericAnswer("01:00"))
    }
    
    func testInformalOneOClockAcceptsThirteenHundredEquivalent() {
        let item = GeneratedItem(
            numericString: "01:00",
            targetText: "ein Uhr",
            type: .time(hour: 1, minute: 0),
            timeStyle: .informal
        )
        
        XCTAssertTrue(item.matchesNumericAnswer("01:00"))
        XCTAssertTrue(item.matchesNumericAnswer("13:00"))
        XCTAssertFalse(item.matchesNumericAnswer("12:00"))
    }
}
