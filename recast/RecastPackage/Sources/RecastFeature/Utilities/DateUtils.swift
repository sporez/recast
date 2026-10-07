import Foundation

struct DateUtils {
    /// Parses TMDB's fixed `yyyy-MM-dd` dates. POSIX locale and Gregorian calendar keep
    /// parsing correct on devices set to Buddhist/Japanese calendars or non-Latin digits.
    static let inputFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    /// Formats dates sent to TMDB as query parameters.
    static let queryFormatter: DateFormatter = inputFormatter
    
    static let outputFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium // e.g. "Jan 2, 2026"
        formatter.timeStyle = .none
        return formatter
    }()
    
    /// "Jan 2, 2026"; nil when the date is missing or unreadable, so callers can omit it.
    static func formattedDate(_ dateString: String?) -> String? {
        guard let dateString = dateString,
              let date = inputFormatter.date(from: dateString) else {
            return nil
        }
        return outputFormatter.string(from: date)
    }
    
    /// Release date for poster cards: "Sep 16" for dates near today (the last 90 days or the
    /// next 180), "Oct 29, 2027" further ahead, and just the year for anything older, so an
    /// old film never reads like a recent one.
    static func cardDate(_ dateString: String?, relativeTo today: Date = Date(),
                         calendar: Calendar = .current, locale: Locale = .current) -> String? {
        guard let dateString = dateString,
              let date = inputFormatter.date(from: dateString) else {
            return nil
        }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: today),
                                           to: calendar.startOfDay(for: date)).day ?? 0
        switch days {
        case -90...180:
            return date.formatted(.dateTime.month(.abbreviated).day().locale(locale))
        case 181...:
            return date.formatted(.dateTime.month(.abbreviated).day().year().locale(locale))
        default:
            return formatYear(dateString)
        }
    }
    
    /// True for a date after today (an unreleased title). Missing dates count as not in the future.
    static func isInFuture(_ dateString: String?, relativeTo today: Date = Date()) -> Bool {
        guard let dateString, let date = inputFormatter.date(from: dateString) else { return false }
        return date > today
    }

    static func formatYear(_ dateString: String?) -> String? {
        guard let dateString = dateString,
              let date = inputFormatter.date(from: dateString) else {
            return nil
        }
        let year = Calendar(identifier: .gregorian).component(.year, from: date)
        return String(year)
    }
}
