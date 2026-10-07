import Foundation
import Testing
@testable import RecastFeature

@Suite("Filmography")
struct FilmographyTests {
    private func credits(_ json: String) throws -> [PersonCreditItem] {
        try JSONDecoder().decode([PersonCreditItem].self, from: Data(json.utf8))
    }

    private var today: Date {
        DateUtils.inputFormatter.date(from: "2026-10-06")!
    }

    @Test("Only departments the person has, Acting first")
    func departments() throws {
        let cast = try credits(#"[{"id": 1, "title": "A", "media_type": "movie"}]"#)
        let crew = try credits(#"""
        [{"id": 2, "title": "B", "media_type": "movie", "job": "Screenplay", "department": "Writing"},
         {"id": 3, "title": "C", "media_type": "movie", "job": "Director", "department": "Directing"},
         {"id": 4, "title": "D", "media_type": "movie", "job": "Thanks", "department": "Something New"}]
        """#)
        #expect(Filmography.departments(cast: cast, crew: crew) == ["Acting", "Directing", "Writing", "Something New"])
        #expect(Filmography.departments(cast: [], crew: crew).first == "Directing")
    }

    @Test func defaultDepartmentPrefersKnownFor() {
        #expect(Filmography.defaultDepartment(knownFor: "Directing", in: ["Acting", "Directing"]) == "Directing")
        #expect(Filmography.defaultDepartment(knownFor: "Sound", in: ["Acting", "Directing"]) == "Acting")
        #expect(Filmography.defaultDepartment(knownFor: nil, in: []) == nil)
    }

    @Test("Jobs on the same title merge into one row")
    func jobsMerge() throws {
        let crew = try credits(#"""
        [{"id": 7, "title": "Film", "media_type": "movie", "job": "Director", "department": "Directing", "release_date": "2017-10-02"},
         {"id": 7, "title": "Film", "media_type": "movie", "job": "Executive Producer", "department": "Production"},
         {"id": 7, "title": "Film", "media_type": "movie", "job": "Producer", "department": "Production"}]
        """#)
        let production = Filmography.entries(for: "Production", cast: [], crew: crew)
        #expect(production.map(\.role) == ["Executive Producer, Producer"])
        #expect(Filmography.entries(for: "Directing", cast: [], crew: crew).map(\.role) == ["Director"])
    }

    @Test("TV roles keep their episode count; zero means unknown")
    func episodeCounts() throws {
        let cast = try credits(#"""
        [{"id": 1668, "name": "Friends", "media_type": "tv", "character": "Chandler Bing", "episode_count": 236, "first_air_date": "1994-09-22"},
         {"id": 9, "name": "Guest Spot", "media_type": "tv", "character": "Himself", "episode_count": 0}]
        """#)
        let entries = Filmography.entries(for: "Acting", cast: cast, crew: [])
        #expect(entries.map(\.episodeCount) == [236, nil])
        #expect(entries.first?.role == "Chandler Bing")
    }

    @Test("Upcoming (future or undated) comes first, then years newest first")
    func grouping() throws {
        let cast = try credits(#"""
        [{"id": 1, "title": "Old", "media_type": "movie", "release_date": "2009-03-11"},
         {"id": 2, "title": "Recent", "media_type": "movie", "release_date": "2024-05-01"},
         {"id": 3, "title": "Earlier Same Year", "media_type": "movie", "release_date": "2024-01-15"},
         {"id": 4, "title": "Announced", "media_type": "movie"},
         {"id": 5, "title": "Next Year", "media_type": "movie", "release_date": "2027-12-15"},
         {"id": 6, "title": "Soon", "media_type": "movie", "release_date": "2026-11-01"}]
        """#)
        let groups = Filmography.groups(Filmography.entries(for: "Acting", cast: cast, crew: []), today: today)
        #expect(groups.map(\.title) == ["Upcoming", "2024", "2009"])
        #expect(groups[0].entries.map(\.title) == ["Soon", "Next Year", "Announced"])
        #expect(groups[1].entries.map(\.title) == ["Recent", "Earlier Same Year"])
    }
}
