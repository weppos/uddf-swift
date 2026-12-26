import Foundation

extension Double {
    /// Rounds a converted value to remove binary floating point noise
    ///
    /// A value too large to hold the requested decimals is returned unchanged.
    func rounded(decimals: Int) -> Double {
        let scale = pow(10, Double(decimals))
        let scaled = self * scale

        // A Double holds every integer only up to 2^53.
        guard abs(scaled) < 0x1p53 else { return self }

        // The division gives the closest Double; a multiplication by the inverse does not.
        // The addition changes -0.0 to 0.0.
        return scaled.rounded() / scale + 0
    }

    /// Rounds to 6 decimals when the result converts back exactly, and to the given decimals otherwise
    ///
    /// For some factors, no single number of decimals keeps short values in both units.
    func rounded(decimals: Int, convertsBack: (Double) -> Bool) -> Double {
        let short = rounded(decimals: 6)
        return convertsBack(short) ? short : rounded(decimals: decimals)
    }
}
