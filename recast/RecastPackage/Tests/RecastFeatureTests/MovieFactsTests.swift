import Foundation
import Testing
@testable import RecastFeature

@Suite("Movie facts")
struct MovieFactsTests {
    @Test("Collection, original title and language, and studios decode")
    func factsDecode() throws {
        let json = #"""
        {"id": 284053, "title": "Thor: Ragnarok", "original_title": "Thor: Ragnarok", "original_language": "en",
         "belongs_to_collection": {"id": 131296, "name": "Thor Collection", "poster_path": "/c.jpg"},
         "production_companies": [{"id": 420, "name": "Marvel Studios"}]}
        """#
        let movie = try JSONDecoder().decode(Movie.self, from: Data(json.utf8))
        #expect(movie.belongsToCollection?.name == "Thor Collection")
        #expect(movie.originalLanguage == "en")
        #expect(movie.productionCompanies?.map(\.name) == ["Marvel Studios"])
    }

    private let releaseDates = #"""
    {"results": [
        {"iso_3166_1": "US", "release_dates": [
            {"certification": "", "release_date": "2017-10-10T00:00:00.000Z", "type": 1},
            {"certification": "PG-13", "release_date": "2017-11-03T00:00:00.000Z", "type": 3}]},
        {"iso_3166_1": "GB", "release_dates": [
            {"certification": "12A", "release_date": "2017-10-24T00:00:00.000Z", "type": 3}]},
        {"iso_3166_1": "FR", "release_dates": [{"certification": "", "release_date": "2017-10-25T00:00:00.000Z", "type": 3}]}
    ]}
    """#

    @Test("Certification for the region, preferring theatrical, falling back to the US")
    func certification() throws {
        let response = try JSONDecoder().decode(ReleaseDatesResponse.self, from: Data(releaseDates.utf8))
        #expect(response.certification(for: "US") == "PG-13")
        #expect(response.certification(for: "GB") == "12A")
        #expect(response.certification(for: "FR") == "PG-13")
    }

    @Test func noCertificationAnywhere() throws {
        let response = try JSONDecoder().decode(ReleaseDatesResponse.self, from: Data(#"{"results": []}"#.utf8))
        #expect(response.certification(for: "US") == nil)
    }
}
