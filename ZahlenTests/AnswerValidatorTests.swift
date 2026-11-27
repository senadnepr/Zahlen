import XCTest
@testable import Zahlen

final class AnswerValidatorTests: XCTestCase {
    func testSpeakingModePrefersSpokenAnswer() {
        let item = GeneratedItem(
            numericString: "19:45",
            targetText: "viertel vor acht",
            type: .time(hour: 19, minute: 45),
            timeStyle: .informal
        )
        
        let result = AnswerValidator.validate(
            item: item,
            answer: UserAnswer(
                digits: "08:45",
                spoken: "07:45",
                direction: .speaking
            )
        )
        
        XCTAssertTrue(result.isCorrect)
        XCTAssertEqual(result.answerKind, .spoken)
    }
    
    func testHearingModeUsesDigitsAnswer() {
        let item = GeneratedItem(
            numericString: "42",
            targetText: "zweiundvierzig", 
            type: .number(42)
        )
        
        let result = AnswerValidator.validate(
            item: item,
            answer: UserAnswer(
                digits: "42",
                spoken: "",
                direction: .hearing
            )
        )
        
        XCTAssertTrue(result.isCorrect)
        XCTAssertEqual(result.answerKind, .digits)
    }
    
    func testDigitsFallbackUsesCanonicalTimeRule() {
        let item = GeneratedItem(
            numericString: "19:45",
            targetText: "neunzehn Uhr fünfundvierzig",
            type: .time(hour: 19, minute: 45),
            timeStyle: .formal
        )
        
        let result = AnswerValidator.validate(
            item: item,
            answer: UserAnswer(
                digits: "07:45",
                spoken: "",
                direction: .hearing
            )
        )
        
        XCTAssertFalse(result.isCorrect)
        XCTAssertEqual(result.answerKind, .digits)
    }
    
    func testEmptyAnswerReturnsNoKind() {
        let item = GeneratedItem(
            numericString: "21",
            targetText: "einundzwanzig",
            type: .number(21)
        )
        
        let result = AnswerValidator.validate(
            item: item,
            answer: UserAnswer(
                digits: "",
                spoken: "",
                direction: .hearing
            )
        )
        
        XCTAssertFalse(result.isCorrect)
        XCTAssertNil(result.answerKind)
    }
}
