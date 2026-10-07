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
    
    static let monthDayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("MMMMd")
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
    
    static func formatMonthDay(_ dateString: String?) -> String? {
        guard let dateString = dateString,
              let date = inputFormatter.date(from: dateString) else {
            return nil
        }
        return monthDayFormatter.string(from: date)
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
