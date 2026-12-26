import XCTest
@testable import UDDF

final class DoubleRoundingTests: XCTestCase {
    func testRoundsToRequestedDecimals() {
        XCTAssertEqual(305.84999999999997.rounded(decimals: 9), 305.85)
        XCTAssertEqual(1.23456.rounded(decimals: 3), 1.235)
        XCTAssertEqual((-1.23456).rounded(decimals: 3), -1.235)
    }

    func testReturnsValueTooLargeForDecimalsUnchanged() {
        let value = 123_456_789_012.34567

        XCTAssertEqual(value.rounded(decimals: 9), value)
        XCTAssertEqual(Double.greatestFiniteMagnitude.rounded(decimals: 9), .greatestFiniteMagnitude)
    }

    func testReturnsNonFiniteValueUnchanged() {
        XCTAssertEqual(Double.infinity.rounded(decimals: 9), .infinity)
        XCTAssertTrue(Double.nan.rounded(decimals: 9).isNaN)
    }

    func testRoundsSmallNegativeValueToPositiveZero() {
        XCTAssertEqual((-1e-12).rounded(decimals: 9).sign, .plus)
    }
}
