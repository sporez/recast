import Foundation

/// TMDB's user rating scale: 0.5 to 10 in half steps.
enum RatingScale {
    static let range: ClosedRange<Double> = 0.5...10
    static let step = 0.5

    /// Snaps any value onto the scale.
    static func normalized(_ value: Double) -> Double {
        let snapped = (value / step).rounded() * step
        return min(max(snapped, range.lowerBound), range.upperBound)
    }

    /// "8" or "7.5".
    static func text(_ value: Double) -> String {
        value.rounded() == value ? String(Int(value)) : String(format: "%.1f", value)
    }

    /// How full each of five stars is (0...1), so 7.5/10 shows three and three-quarter stars.
    static func starFills(_ value: Double) -> [Double] {
        let stars = value / 2
        return (0..<5).map { index in min(max(stars - Double(index), 0), 1) }
    }
}
