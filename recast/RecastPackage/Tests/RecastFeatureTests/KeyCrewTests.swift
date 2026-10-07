import Foundation
import Testing
@testable import RecastFeature

@Suite("Key crew")
struct KeyCrewTests {
    private func crew(_ json: String) throws -> [CrewMember] {
        try JSONDecoder().decode(Credits.self, from: Data(#"{"cast": [], "crew": [\#(json)]}"#.utf8)).crew
    }

    @Test("Every director, then up to three writers ranked by job, each listed once")
    func movieLines() throws {
        let members = try crew(#"""
        {"id": 1, "name": "Anthony Russo", "job": "Director", "department": "Directing"},
        {"id": 2, "name": "Joe Russo", "job": "Director", "department": "Directing"},
        {"id": 3, "name": "Story Person", "job": "Story", "department": "Writing"},
        {"id": 4, "name": "Stephen McFeely", "job": "Screenplay", "department": "Writing"},
        {"id": 5, "name": "Christopher Markus", "job": "Screenplay", "department": "Writing"},
        {"id": 4, "name": "Stephen McFeely", "job": "Characters", "department": "Writing"},
        {"id": 6, "name": "Comic Author", "job": "Characters", "department": "Writing"},
        {"id": 7, "name": "Producer", "job": "Producer", "department": "Production"}
        """#)
        let lines = KeyCrew.lines(crew: members)
        #expect(lines.map(\.label) == ["Directed by", "Written by"])
        #expect(lines[0].people.map(\.name) == ["Anthony Russo", "Joe Russo"])
        #expect(lines[1].people.map(\.name) == ["Stephen McFeely", "Christopher Markus", "Story Person"])
        #expect(lines[1].people.first?.role == "Screenplay")
    }

    @Test func tvShowsCreators() throws {
        let creators = try JSONDecoder().decode([Creator].self, from: Data(#"[{"id": 1, "name": "David Crane"}, {"id": 2, "name": "Marta Kauffman"}]"#.utf8))
        let lines = KeyCrew.lines(crew: [], creators: creators)
        #expect(lines.map(\.label) == ["Created by"])
        #expect(lines[0].people.map(\.role) == ["Creator", "Creator"])
    }

    @Test func noKeyCrew() {
        #expect(KeyCrew.lines(crew: []).isEmpty)
    }
}
