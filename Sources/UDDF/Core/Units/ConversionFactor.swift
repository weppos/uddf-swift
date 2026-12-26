/// Exact factors between imperial units and UDDF units
enum ConversionFactor {
    static let metersPerFoot = 0.3048
    static let cubicMetersPerCubicFoot = 0.028316846592

    /// 1 PSI is 0.45359237 kg × 9.80665 m/s² over 0.0254² m²
    static let pascalsPerPSI = 6894.757293168361
}
