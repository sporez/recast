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

    @Test(arguments: [
        ("1994-09-23", "1994"),         // an old film shows its year, not "September 23"
        ("2026-07-01", "2026"),         // more than 90 days ago
        ("2026-09-16", "Sep 16"),       // recent
        ("2026-10-29", "Oct 29"),       // coming soon
        ("2027-12-15", "Dec 15, 2027"), // more than 180 days ahead
    ])
    func cardDateRelativeToToday(date: String, expected: String) throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let today = try #require(calendar.date(from: DateComponents(year: 2026, month: 10, day: 6, hour: 12)))
        #expect(DateUtils.cardDate(date, relativeTo: today, calendar: calendar, locale: Locale(identifier: "en_US")) == expected)
    }

    @Test func cardDateOmitsMissingDates() {
        #expect(DateUtils.cardDate(nil) == nil)
        #expect(DateUtils.cardDate("") == nil)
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
