import XCTest
@testable import UDDF

final class AltitudeTests: XCTestCase {
    func testMetersToFeetConversion() {
        let altitude = Altitude(meters: 1000)

        XCTAssertEqual(altitude.meters, 1000.0)
        XCTAssertEqual(altitude.feet, 3280.83989501)
    }

    func testFeetToMetersConversion() {
        let altitude = Altitude(feet: 5000)

        XCTAssertEqual(altitude.feet, 5000.0)
        XCTAssertEqual(altitude.meters, 1524.0)
    }

    func testConversionRemovesFloatingPointNoise() {
        XCTAssertEqual(Altitude(feet: 1.1).meters, 0.33528)
        XCTAssertEqual(Altitude(meters: 0.9144).feet, 3.0)
    }

    func testShortDecimalsSurviveConversionBothWays() {
        for tenths in -1_000...300_000 {
            let value = Double(tenths) / 10

            XCTAssertEqual(Altitude(feet: value).feet, value)
        }
    }

    func testComparable() {
        XCTAssertLessThan(Altitude(meters: 500), Altitude(meters: 1500))
    }

    func testCodableRoundTrip() throws {
        let altitude = Altitude(meters: 1200)
        let data = try JSONEncoder().encode(altitude)
        let decoded = try JSONDecoder().decode(Altitude.self, from: data)

        XCTAssertEqual(decoded.meters, altitude.meters)
    }

    func testNativeValueSurvivesRoundTripUnchanged() throws {
        let value = 1234.5678901234567
        let original = Altitude(meters: value)
        let decoded = try JSONDecoder().decode(Altitude.self, from: JSONEncoder().encode(original))

        XCTAssertEqual(original.meters, value)
        XCTAssertEqual(decoded.meters, value)
    }
}
