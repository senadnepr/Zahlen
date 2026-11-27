import XCTest
@testable import Zahlen

final class NumberGeneratorTests: XCTestCase {
    func testAllNumbersBucketsCoverEachDigitLengthEvenly() {
        XCTAssertEqual(NumberGenerator.rangeForAllNumbersBucket(0), 0...9)
        XCTAssertEqual(NumberGenerator.rangeForAllNumbersBucket(1), 10...99)
        XCTAssertEqual(NumberGenerator.rangeForAllNumbersBucket(2), 100...999)
        XCTAssertEqual(NumberGenerator.rangeForAllNumbersBucket(3), 1000...9999)
    }
    
    func testAllNumbersOutOfRangeBucketFallsBackToFourDigits() {
        XCTAssertEqual(NumberGenerator.rangeForAllNumbersBucket(99), 1000...9999)
    }
}
