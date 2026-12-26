import XCTest
@testable import UDDF

final class TemperatureTests: XCTestCase {
    func testCelsiusConversion() {
        let temperature = Temperature(celsius: 20)

        XCTAssertEqual(temperature.kelvin, 293.15)
        XCTAssertEqual(temperature.celsius, 20.0)
        XCTAssertEqual(temperature.fahrenheit, 68.0)
    }

    func testFahrenheitInitializer() {
        let temperature = Temperature(fahrenheit: 68)

        XCTAssertEqual(temperature.kelvin, 293.15)
        XCTAssertEqual(temperature.fahrenheit, 68.0)
        XCTAssertEqual(temperature.celsius, 20.0)
    }

    func testKelvinInitializer() {
        let temperature = Temperature(kelvin: 273.15)

        XCTAssertEqual(temperature.kelvin, 273.15)
        XCTAssertEqual(temperature.celsius, 0.0)
        XCTAssertEqual(temperature.fahrenheit, 32.0)
    }

    func testConversionRemovesFloatingPointNoise() {
        XCTAssertEqual(Temperature(celsius: 32.7).kelvin, 305.85)
        XCTAssertEqual(Temperature(kelvin: 305.85).celsius, 32.7)
        XCTAssertEqual(Temperature(fahrenheit: 100.1).fahrenheit, 100.1)
    }

    func testZeroFahrenheitHasNoNegativeSign() {
        XCTAssertEqual(Temperature(fahrenheit: 0).fahrenheit.sign, .plus)
    }

    func testShortDecimalsSurviveConversionBothWays() {
        for tenths in -1_000...2_000 {
            let value = Double(tenths) / 10

            XCTAssertEqual(Temperature(celsius: value).celsius, value)
            XCTAssertEqual(Temperature(fahrenheit: value).fahrenheit, value)
        }
    }

    func testComparable() {
        XCTAssertLessThan(Temperature(celsius: 10), Temperature(celsius: 20))
    }

    func testCodableRoundTrip() throws {
        let temperature = Temperature(celsius: 25)
        let data = try JSONEncoder().encode(temperature)
        let decoded = try JSONDecoder().decode(Temperature.self, from: data)

        XCTAssertEqual(decoded.kelvin, temperature.kelvin)
    }

    func testNativeValueSurvivesRoundTripUnchanged() throws {
        let value = 305.84999999999997
        let original = Temperature(kelvin: value)
        let decoded = try JSONDecoder().decode(Temperature.self, from: JSONEncoder().encode(original))

        XCTAssertEqual(original.kelvin, value)
        XCTAssertEqual(decoded.kelvin, value)
    }
}
