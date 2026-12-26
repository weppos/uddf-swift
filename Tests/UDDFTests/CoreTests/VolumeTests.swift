import XCTest
@testable import UDDF

final class VolumeTests: XCTestCase {
    func testLitersConversion() {
        let volume = Volume(liters: 12)

        XCTAssertEqual(volume.cubicMeters, 0.012)
        XCTAssertEqual(volume.liters, 12.0)
        XCTAssertEqual(volume.cubicFeet, 0.423776001)
    }

    func testCubicMetersInitializer() {
        let volume = Volume(cubicMeters: 0.012)

        XCTAssertEqual(volume.cubicMeters, 0.012)
        XCTAssertEqual(volume.liters, 12.0)
    }

    func testCubicFeetInitializer() {
        let volume = Volume(cubicFeet: 80)

        XCTAssertEqual(volume.cubicMeters, 2.26534772736)
        XCTAssertEqual(volume.cubicFeet, 80.0)
        XCTAssertEqual(volume.liters, 2265.34772736)
    }

    func testCubicFeetUseExactFootDefinition() {
        XCTAssertEqual(Volume(cubicFeet: 1).cubicMeters, 0.028316846592)
        XCTAssertEqual(Volume(cubicMeters: 0.028316846592).cubicFeet, 1.0)
    }

    func testShortDecimalsSurviveConversionBothWays() {
        for tenths in 0...10_000 {
            let value = Double(tenths) / 10

            XCTAssertEqual(Volume(liters: value).liters, value)
            XCTAssertEqual(Volume(cubicFeet: value).cubicFeet, value)
        }
    }

    func testComparable() {
        XCTAssertLessThan(Volume(liters: 7), Volume(liters: 12))
    }

    func testCodableRoundTrip() throws {
        let volume = Volume(liters: 12)
        let data = try JSONEncoder().encode(volume)
        let decoded = try JSONDecoder().decode(Volume.self, from: data)

        XCTAssertEqual(decoded.cubicMeters, volume.cubicMeters)
        XCTAssertEqual(decoded.liters, 12.0)
    }

    func testNativeValueSurvivesRoundTripUnchanged() throws {
        let value = 0.012345678901234567
        let original = Volume(cubicMeters: value)
        let decoded = try JSONDecoder().decode(Volume.self, from: JSONEncoder().encode(original))

        XCTAssertEqual(original.cubicMeters, value)
        XCTAssertEqual(decoded.cubicMeters, value)
    }
}
