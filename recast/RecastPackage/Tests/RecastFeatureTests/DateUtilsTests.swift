import Foundation
import Testing
@testable import RecastFeature

@Suite("Date handling")
struct DateUtilsTests {
    @Test func formatYearHandlesBadInput() {
        #expect(DateUtils.formatYear("2024-06-01") == "2024")
        #expect(DateUtils.formatYear(nil) == nil)
        #expect(DateUtils.formatYear("") == nil)
        #expect(DateUtils.formatYear("June 2024") == nil)
    }

    @Test func formattedDateOmitsMissingDates() {
        #expect(DateUtils.formattedDate(nil) == nil)
        #expect(DateUtils.formattedDate("") == nil)
        #expect(DateUtils.formattedDate("garbage") == nil)
        #expect(DateUtils.formattedDate("2024-06-01") != nil)
    }

    @Test func queryFormatterIgnoresDeviceCalendar() {
        #expect(DateUtils.queryFormatter.calendar.identifier == .gregorian)
        #expect(DateUtils.queryFormatter.locale.identifier == "en_US_POSIX")
    }

    @Test(arguments: [
        (DateRangeType.past7Days, "2026-02-22", "2026-03-01"),
        (DateRangeType.next30Days, "2026-03-01", "2026-03-31"),
    ])
    func dateRangeRelativeToFixedDay(range: DateRangeType, gte: String, lte: String) throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let today = try #require(calendar.date(from: DateComponents(year: 2026, month: 3, day: 1, hour: 12)))
        let result = range.dateRange(relativeTo: today, calendar: calendar)
        #expect(result.gte == gte)
        #expect(result.lte == lte)
    }

    @Test func dateRangeWithBuddhistCalendarStillProducesGregorianStrings() throws {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = .current
        let today = try #require(gregorian.date(from: DateComponents(year: 2026, month: 3, day: 1, hour: 12)))
        var buddhist = Calendar(identifier: .buddhist)
        buddhist.timeZone = .current
        let result = DateRangeType.past7Days.dateRange(relativeTo: today, calendar: buddhist)
        #expect(result.lte == "2026-03-01")
    }
}
