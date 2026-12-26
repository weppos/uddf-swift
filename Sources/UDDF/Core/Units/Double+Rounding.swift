import Foundation

extension Double {
    /// Rounds a value before storage to remove the binary floating point noise of a conversion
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
}
