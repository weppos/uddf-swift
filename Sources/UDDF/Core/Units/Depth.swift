import Foundation

/// Depth measurement with automatic unit conversion
///
/// UDDF stores depths in meters. This type provides automatic conversion
/// to feet and other common depth units.
public struct Depth: Codable, Equatable, Hashable, Sendable {
    /// Depth in meters (UDDF standard unit)
    public var meters: Double

    public init(meters: Double) {
        self.meters = meters
    }

    public init(feet: Double) {
        // 1 foot = 0.3048 meters
        self.meters = (feet * 0.3048).rounded(decimals: 9)
    }

    /// Depth in feet
    public var feet: Double {
        (meters / 0.3048).rounded(decimals: 8)
    }

    // MARK: - Codable

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        meters = try container.decode(Double.self)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(meters)
    }
}

// MARK: - Comparable

extension Depth: Comparable {
    public static func < (lhs: Depth, rhs: Depth) -> Bool {
        lhs.meters < rhs.meters
    }
}

// MARK: - CustomStringConvertible

extension Depth: CustomStringConvertible {
    public var description: String {
        "\(meters)m"
    }
}
