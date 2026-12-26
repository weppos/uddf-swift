import XCTest
@testable import UDDF

final class PressureTests: XCTestCase {
    func testBarConversion() {
        let pressure = Pressure(bar: 200)

        XCTAssertEqual(pressure.pascals, 20_000_000)
        XCTAssertEqual(pressure.bar, 200.0)
        XCTAssertEqual(pressure.psi, 2900.754754604)
        XCTAssertEqual(pressure.atmospheres, 197.384653343)
    }

    func testPSIInitializer() {
        let pressure = Pressure(psi: 3000)

        XCTAssertEqual(pressure.pascals, 20_684_271.879505)
        XCTAssertEqual(pressure.psi, 3000.0)
        XCTAssertEqual(pressure.bar, 206.84271879505)
    }

    func testAtmospheresInitializer() {
        let pressure = Pressure(atmospheres: 1)

        XCTAssertEqual(pressure.pascals, 101_325)
        XCTAssertEqual(pressure.bar, 1.01325)
    }

    func testPSIUsesExactDefinition() {
        XCTAssertEqual(Pressure(psi: 1).pascals, 6894.757293)
        XCTAssertEqual(Pressure(psi: 1_000_000).pascals, 6_894_757_293.168361)
        XCTAssertEqual(Pressure(pascals: 6894.757293168361).psi, 1.0)
    }

    func testConversionRemovesFloatingPointNoise() {
        XCTAssertEqual(Pressure(bar: 0.55).pascals, 55_000.0)
        XCTAssertEqual(Pressure(pascals: 55_000.00000000001).bar, 0.55)
    }

    func testShortDecimalsSurviveConversionBothWays() {
        for tenths in 0...50_000 {
            let value = Double(tenths) / 10

            XCTAssertEqual(Pressure(bar: value).bar, value)
            XCTAssertEqual(Pressure(psi: value).psi, value)
            XCTAssertEqual(Pressure(atmospheres: value).atmospheres, value)
        }
    }

    func testComparable() {
        XCTAssertLessThan(Pressure(bar: 50), Pressure(bar: 200))
    }

    func testCodableRoundTrip() throws {
        let pressure = Pressure(bar: 232)
        let data = try JSONEncoder().encode(pressure)
        let decoded = try JSONDecoder().decode(Pressure.self, from: data)

        XCTAssertEqual(decoded.pascals, pressure.pascals)
    }

    func testNativeValueSurvivesRoundTripUnchanged() throws {
        let value = 55000.00000000001
        let original = Pressure(pascals: value)
        let decoded = try JSONDecoder().decode(Pressure.self, from: JSONEncoder().encode(original))

        XCTAssertEqual(original.pascals, value)
        XCTAssertEqual(decoded.pascals, value)
    }
}
