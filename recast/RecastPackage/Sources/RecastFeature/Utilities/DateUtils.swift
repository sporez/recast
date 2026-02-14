import Foundation

struct DateUtils {
    static let inputFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
    
    static let outputFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium // e.g. "Jan 2, 2026"
        formatter.timeStyle = .none
        return formatter
    }()
    
    static let monthDayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM d"
        return formatter
    }()
    
    static func formatDate(_ dateString: String?) -> String {
        guard let dateString = dateString,
              let date = inputFormatter.date(from: dateString) else {
            return "Unknown"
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
        let calendar = Calendar.current
        let year = calendar.component(.year, from: date)
        return String(year)
    }
}
