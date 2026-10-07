import Foundation
import Testing
@testable import RecastFeature

@Suite("Title summary")
struct TitleSummaryTests {
    private func movie(_ fields: String) throws -> Movie {
        try JSONDecoder().decode(Movie.self, from: Data(#"{"id": 1, "title": "Thor: Ragnarok", \#(fields)}"#.utf8))
    }

    private func show(_ fields: String) throws -> TVShow {
        try JSONDecoder().decode(TVShow.self, from: Data(#"{"id": 1, "name": "Friends", \#(fields)}"#.utf8))
    }

    private let today = DateUtils.inputFormatter.date(from: "2026-10-06")!

    @Test func movieLine() throws {
        let thor = try movie(#""release_date": "2017-10-02", "runtime": 131"#)
        #expect(TitleSummary.movieLine(thor, certification: "PG-13", today: today) == "2017 · 2h 11m · PG-13")
    }

    @Test("An unreleased film says when it's coming instead of a bare date and 0h 0m")
    func unreleasedMovieLine() throws {
        let secretWars = try movie(#""release_date": "2027-12-15", "runtime": 0"#)
        let line = try #require(TitleSummary.movieLine(secretWars, certification: nil, today: today))
        #expect(line.hasPrefix("Coming "))
        #expect(!line.contains("0h"))
    }

    @Test func tvLine() throws {
        let friends = try show(#""first_air_date": "1994-09-22", "last_air_date": "2004-05-06", "status": "Ended", "number_of_seasons": 10, "networks": [{"id": 6, "name": "NBC"}]"#)
        #expect(TitleSummary.tvLine(friends, contentRating: "TV-14") == "1994–2004 · 10 Seasons · NBC · TV-14")
    }

    @Test("Details list only what's known; money is always US dollars")
    func movieFacts() throws {
        let thor = try movie(#"""
        "release_date": "2017-10-02", "status": "Released", "original_title": "Thor: Ragnarok", "original_language": "en",
        "production_companies": [{"id": 420, "name": "Marvel Studios"}], "budget": 180000000, "revenue": 0
        """#)
        let facts = TitleSummary.movieFacts(thor, locale: Locale(identifier: "en_GB"))
        #expect(facts.map(\.label) == ["Released", "Status", "Language", "Studio", "Budget"])
        #expect(facts.last?.value.contains("US$") == true || facts.last?.value.contains("$") == true)
        #expect(facts.last?.value.contains("£") == false)
    }

    @Test func tvFacts() throws {
        let friends = try show(#""first_air_date": "1994-09-22", "status": "Ended", "number_of_episodes": 236, "episode_run_time": [22]"#)
        #expect(TitleSummary.tvFacts(friends).map(\.label) == ["First Aired", "Status", "Episodes", "Episode Length"])
    }
}
