import XCTest
@testable import UDDF

final class DepthTests: XCTestCase {
    func testMetersToFeetConversion() {
        let depth = Depth(meters: 10)

        XCTAssertEqual(depth.meters, 10.0)
        XCTAssertEqual(depth.feet, 32.80839895013123, accuracy: 1e-12)
    }

    func testFeetToMetersConversion() {
        let depth = Depth(feet: 40)

        XCTAssertEqual(depth.meters, 12.192, accuracy: 1e-12)
        XCTAssertEqual(depth.feet, 40.0, accuracy: 1e-12)
        XCTAssertEqual(depth.meters, Altitude(feet: 40).meters)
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
}
