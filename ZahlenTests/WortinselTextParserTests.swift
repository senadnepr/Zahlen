import XCTest
@testable import Zahlen

final class WortinselTextParserTests: XCTestCase {
    func testParsesDashSeparatedLines() {
        let input = """
        Darf ich anfangen? — Можна я почну?
        Ich fange gern an. - Я із задоволенням почну.
        Und wie ist das bei Ihnen? – А як у Вас?
        """

        let cards = WortinselTextParser.parse(input)
        XCTAssertEqual(cards.count, 3)
        XCTAssertEqual(cards[0].german, "Darf ich anfangen?")
        XCTAssertEqual(cards[0].ukrainian, "Можна я почну?")
        XCTAssertEqual(cards[1].german, "Ich fange gern an.")
        XCTAssertEqual(cards[1].ukrainian, "Я із задоволенням почну.")
        XCTAssertEqual(cards[2].german, "Und wie ist das bei Ihnen?")
        XCTAssertEqual(cards[2].ukrainian, "А як у Вас?")
    }

    func testParsesAlternatingLinesWithNumbers() {
        let input = """
        1. Darf ich anfangen?
        Можна я почну?

        2. Ich fange gern an.
        Я із задоволенням почну.
        """

        let cards = WortinselTextParser.parse(input)
        XCTAssertEqual(cards.count, 2)
        XCTAssertEqual(cards[0].german, "Darf ich anfangen?")
        XCTAssertEqual(cards[0].ukrainian, "Можна я почну?")
        XCTAssertEqual(cards[1].german, "Ich fange gern an.")
        XCTAssertEqual(cards[1].ukrainian, "Я із задоволенням почну.")
    }

    func testParsesParenthesesAndReversedOrder() {
        let input = """
        Darf ich anfangen? (Можна я почну?)
        Я із задоволенням почну. — Ich fange gern an.
        """

        let cards = WortinselTextParser.parse(input)
        XCTAssertEqual(cards.count, 2)
        XCTAssertEqual(cards[0].german, "Darf ich anfangen?")
        XCTAssertEqual(cards[0].ukrainian, "Можна я почну?")
        XCTAssertEqual(cards[1].german, "Ich fange gern an.")
        XCTAssertEqual(cards[1].ukrainian, "Я із задоволенням почну.")
    }

    func testParsesGermanOnlyLines() {
        let input = """
        1. Darf ich anfangen?
        2. Ich fange gern an.
        Und wie ist das bei Ihnen?
        """

        let cards = WortinselTextParser.parse(input)
        XCTAssertEqual(cards.count, 3)
        XCTAssertEqual(cards[0].german, "Darf ich anfangen?")
        XCTAssertEqual(cards[0].ukrainian, "")
        XCTAssertEqual(cards[1].german, "Ich fange gern an.")
        XCTAssertEqual(cards[1].ukrainian, "")
        XCTAssertEqual(cards[2].german, "Und wie ist das bei Ihnen?")
        XCTAssertEqual(cards[2].ukrainian, "")
    }
}
