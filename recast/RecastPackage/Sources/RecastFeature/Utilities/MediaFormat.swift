import Foundation

/// Display strings for title metadata. Missing or zero values return nil so callers can
/// leave them out instead of showing placeholders like "0h 0m" or "0 Seasons".
enum MediaFormat {
    /// "45m", "2h", "2h 5m"; nil when unknown (TMDB reports 0 for unknown runtimes).
    static func runtime(minutes: Int?) -> String? {
        guard let minutes, minutes > 0 else { return nil }
        let hours = minutes / 60
        let remainder = minutes % 60
        if hours == 0 { return "\(remainder)m" }
        if remainder == 0 { return "\(hours)h" }
        return "\(hours)h \(remainder)m"
    }

    /// "1 Season", "10 Seasons"; nil when unknown or zero.
    static func seasonCount(_ count: Int?) -> String? {
        guard let count, count > 0 else { return nil }
        return count == 1 ? "1 Season" : "\(count) Seasons"
    }

    /// "1 ep", "24 eps"; nil when unknown or zero.
    static func episodeCount(_ count: Int?) -> String? {
        guard let count, count > 0 else { return nil }
        return count == 1 ? "1 ep" : "\(count) eps"
    }

    /// "0 items", "1 item", "2 items".
    static func itemCount(_ count: Int) -> String {
        count == 1 ? "1 item" : "\(count) items"
    }
}
