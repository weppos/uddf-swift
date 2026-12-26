import XCTest
@testable import UDDF

final class DepthTests: XCTestCase {
    func testMetersToFeetConversion() {
        let depth = Depth(meters: 10)

        XCTAssertEqual(depth.meters, 10.0)
        XCTAssertEqual(depth.feet, 32.80839895)
    }

    func testFeetToMetersConversion() {
        let depth = Depth(feet: 33)

        XCTAssertEqual(depth.feet, 33.0)
        XCTAssertEqual(depth.meters, 10.0584)
    }

    func testFeetUseExactFootDefinition() {
        XCTAssertEqual(Depth(feet: 40).meters, 12.192)
        XCTAssertEqual(Depth(meters: 12.192).feet, 40.0)
        XCTAssertEqual(Depth(feet: 40).meters, Altitude(feet: 40).meters)
    }

    func testShortDecimalsSurviveConversionBothWays() {
        for tenths in 0...10_000 {
            let value = Double(tenths) / 10

            XCTAssertEqual(Depth(feet: value).feet, value)
        }
    }

    func testComparable() {
        XCTAssertLessThan(Depth(meters: 5), Depth(meters: 10))
    }

    func testCodableRoundTrip() throws {
        let depth = Depth(meters: 15.5)
        let data = try JSONEncoder().encode(depth)
        let decoded = try JSONDecoder().decode(Depth.self, from: data)

        XCTAssertEqual(decoded.meters, depth.meters)
    }

    func testNativeValueSurvivesRoundTripUnchanged() throws {
        let value = 12.191999609856012
        let original = Depth(meters: value)
        let decoded = try JSONDecoder().decode(Depth.self, from: JSONEncoder().encode(original))

        XCTAssertEqual(original.meters, value)
        XCTAssertEqual(decoded.meters, value)
    }
}
