import Foundation
import Testing
@testable import RecastFeature

@Suite("Cast & Crew sections")
struct CastCrewSectionsTests {
    private func credits(_ json: String) throws -> Credits {
        try JSONDecoder().decode(Credits.self, from: Data(json.utf8))
    }

    @Test("Cast first, then crew departments in a fixed order, jobs merged per person")
    func sections() throws {
        let credits = try credits(#"""
        {"cast": [{"id": 1, "name": "Chris Hemsworth", "character": "Thor"}],
         "crew": [{"id": 9, "name": "Mark Mothersbaugh", "job": "Original Music Composer", "department": "Sound"},
                  {"id": 2, "name": "Taika Waititi", "job": "Director", "department": "Directing"},
                  {"id": 3, "name": "Kevin Feige", "job": "Producer", "department": "Production"},
                  {"id": 3, "name": "Kevin Feige", "job": "Executive Producer", "department": "Production"},
                  {"id": 4, "name": "Someone", "job": "Thing", "department": "Brand New"}]}
        """#)
        let sections = CastCrewSections.build(cast: credits.cast, crew: credits.crew)
        #expect(sections.map(\.title) == ["Cast", "Directing", "Production", "Sound", "Brand New"])
        #expect(sections[2].rows.map(\.role) == ["Producer, Executive Producer"])
        #expect(sections[0].rows.first?.isCast == true)
    }

    @Test("TV aggregate credits list several jobs per person, plus episode counts for cast")
    func tvAggregate() throws {
        let credits = try credits(#"""
        {"cast": [{"id": 1, "name": "Matthew Perry", "total_episode_count": 236, "roles": [{"character": "Chandler Bing", "episode_count": 236}]}],
         "crew": [{"id": 2, "name": "David Crane", "department": "Writing", "jobs": [{"job": "Writer", "episode_count": 20}, {"job": "Story", "episode_count": 3}]}]}
        """#)
        let sections = CastCrewSections.build(cast: credits.cast, crew: credits.crew)
        #expect(sections[0].rows.first?.role == "Chandler Bing")
        #expect(sections[0].rows.first?.episodeCount == 236)
        #expect(sections[1].rows.first?.role == "Writer, Story")
    }

    @Test("Search matches name, character or job and drops empty sections")
    func filter() throws {
        let credits = try credits(#"""
        {"cast": [{"id": 1, "name": "Chris Hemsworth", "character": "Thor"}, {"id": 5, "name": "Tessa Thompson", "character": "Valkyrie"}],
         "crew": [{"id": 2, "name": "Taika Waititi", "job": "Director", "department": "Directing"}]}
        """#)
        let sections = CastCrewSections.build(cast: credits.cast, crew: credits.crew)
        #expect(CastCrewSections.filter(sections, query: "valk").flatMap(\.rows).map(\.name) == ["Tessa Thompson"])
        #expect(CastCrewSections.filter(sections, query: "director").map(\.title) == ["Directing"])
        #expect(CastCrewSections.filter(sections, query: "  ").count == 2)
    }

    @MainActor
    @Test("The screen reuses the title's details request")
    func viewModelUsesDetailsBundle() async {
        let client = StubTMDBClient { _, endpoint in
            guard case .movieDetails(1) = endpoint else { throw StubError() }
            return #"{"id": 1, "title": "Film", "credits": {"cast": [{"id": 7, "name": "Actor"}], "crew": []}}"#
        }
        let viewModel = CastCrewViewModel(source: CreditSource(id: 1, type: .movie, title: "Film"), client: client)
        await viewModel.load()
        #expect(viewModel.sections.map(\.title) == ["Cast"])
    }
}
