import Foundation

enum AdaptiveLayout {
    /// Width at which CastleWaits switches from a 1-column phone list to the
    /// full-width ride board used on the iPhone Duo inner screen, landscape, and iPad.
    static let wideBreakpoint: Double = 600

    static func isWide(width: Double) -> Bool {
        width >= wideBreakpoint
    }

    static func columnCount(forWidth width: Double) -> Int {
        if width >= 1100 { return 3 }
        if isWide(width: width) { return 2 }
        return 1
    }

    /// Rough count of ride cards that fit under the compact header.
    static func estimatedVisibleRideCount(width: Double, height: Double) -> Int {
        let columns = columnCount(forWidth: width)
        let headerAllowance = isWide(width: width) ? 156.0 : 248.0
        let footerAllowance = 32.0
        let rowHeight = isWide(width: width) ? 78.0 : 88.0
        let usable = max(0, height - headerAllowance - footerAllowance)
        let rows = max(1, Int((usable / rowHeight).rounded(.down)))
        return rows * columns
    }
}
