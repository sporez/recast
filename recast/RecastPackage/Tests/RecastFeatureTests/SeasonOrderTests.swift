import Foundation
import Testing
@testable import RecastFeature

@Suite("Season order")
struct SeasonOrderTests {
    private func seasons(_ entries: [(number: Int, airDate: String?)]) throws -> [Season] {
        let items = entries.map { entry in
            let air = entry.airDate.map { "\"\($0)\"" } ?? "null"
            return #"{"id": \#(100 + entry.number), "name": "S\#(entry.number)", "season_number": \#(entry.number), "air_date": \#(air)}"#
        }
        return try JSONDecoder().decode([Season].self, from: Data("[\(items.joined(separator: ","))]".utf8))
    }

    @Test("Specials come after the regular seasons")
    func specialsLast() throws {
        let list = try seasons([(0, "1994-01-01"), (1, "1994-09-22"), (2, "1995-09-21")])
        #expect(list.map(\.seasonNumber) == [0, 1, 2]) // TMDB's order: Specials first
        #expect(list.displayOrder.map(\.seasonNumber) == [1, 2, 0])
    }

    @Test("The latest aired season skips Specials and seasons that haven't started")
    func latestAired() throws {
        let today = try #require(DateUtils.inputFormatter.date(from: "2026-10-06"))
        let list = try seasons([(0, "2026-01-01"), (1, "2024-01-10"), (2, "2025-03-01"), (3, "2027-02-01"), (4, nil)])
        #expect(list.latestAired(asOf: today)?.seasonNumber == 2)
    }

    @Test func noAiredSeasons() throws {
        let today = try #require(DateUtils.inputFormatter.date(from: "2026-10-06"))
        #expect(try seasons([(1, "2027-01-01")]).latestAired(asOf: today) == nil)
    }
}
