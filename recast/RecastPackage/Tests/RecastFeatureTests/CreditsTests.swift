import Foundation
import Testing
@testable import RecastFeature

@Suite("Credits")
struct CreditsTests {
    @Test("Co-directed films list every director, in credit order")
    func directorsIncludesEveryDirector() throws {
        let json = #"""
        {"cast": [], "crew": [
            {"id": 1, "name": "Anthony Russo", "job": "Director", "department": "Directing"},
            {"id": 2, "name": "Stephen McFeely", "job": "Screenplay", "department": "Writing"},
            {"id": 3, "name": "Joe Russo", "job": "Director", "department": "Directing"}
        ]}
        """#
        let credits = try JSONDecoder().decode(Credits.self, from: Data(json.utf8))
        #expect(credits.crew.directors.map(\.name) == ["Anthony Russo", "Joe Russo"])
    }

    @Test func noDirectors() throws {
        let credits = try JSONDecoder().decode(Credits.self, from: Data(#"{"cast": [], "crew": []}"#.utf8))
        #expect(credits.crew.directors.isEmpty)
    }
}
